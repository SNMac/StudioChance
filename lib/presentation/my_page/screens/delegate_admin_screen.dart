import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/domain/entities/store_member_info.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/context_route.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/custom_app_bar.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_caption.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/text_action_button.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_selection_button.dart';
import 'package:studio_chance/presentation/commons/widgets/loading_overlay.dart';
import 'package:studio_chance/presentation/commons/widgets/safe_area_with_padding.dart';
import 'package:studio_chance/presentation/commons/widgets/store_load_failure.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';
import 'package:studio_chance/presentation/providers/store_membership_controller.dart';

/// 관리자 위임. 새 관리자(스태프·뷰어 중 한 명)와 위임 후 내 역할을 고르고, 확인을 받은 뒤
/// 위임한다. 대상자의 수락 없이 바로 적용된다 (GLOSSARY.md "관리자 위임").
///
/// 위임에 성공하면 점포 상세로 돌아가고, 상세 화면은 내 새 역할 기준으로 다시 그려진다.
class DelegateAdminScreen extends ConsumerStatefulWidget {
  const DelegateAdminScreen({super.key, required this.storeId});

  final String storeId;

  @override
  ConsumerState<DelegateAdminScreen> createState() =>
      _DelegateAdminScreenState();
}

class _DelegateAdminScreenState extends ConsumerState<DelegateAdminScreen> {
  /// 되돌리기 어려운 동작이라 미리 골라 두지 않는다
  String? _targetUid;
  UserRole _myNewRole = UserRole.staff;

  @override
  Widget build(BuildContext context) {
    final myUid = ref.watch(
      currentUserProvider.select((user) => user.value?.id),
    );
    final storeAsync = ref.watch(storeDetailProvider(widget.storeId));
    final store = storeAsync.value;
    final isWorking = ref.watch(
      storeMembershipControllerProvider.select((s) => s.isLoading),
    );

    if (store == null && storeAsync.hasError) {
      return Scaffold(
        backgroundColor: context.systemGroupedBackground,
        appBar: const CustomAppBar(title: '관리자 위임'),
        body: Center(
          child: StoreLoadFailure(
            storeId: widget.storeId,
            title: '멤버를 불러오지 못했습니다',
          ),
        ),
      );
    }

    final candidates = [
      for (final member in store?.sortedMemberInfos ?? <StoreMemberInfo>[])
        if (member.user.id != myUid && member.role != UserRole.admin) member,
    ];
    // 고른 멤버가 그 사이 점포를 나갔으면 다시 고르게 한다
    final target = candidates
        .where((member) => member.user.id == _targetUid)
        .firstOrNull;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: context.systemGroupedBackground,
          appBar: const CustomAppBar(title: '관리자 위임'),
          body: SingleChildScrollView(
            child: SafeAreaWithPadding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 24,
                children: [
                  GroupedFormContainer(
                    header: const GroupedFormCaption.header('새 관리자'),
                    children: [
                      for (final member in candidates)
                        TitleSelectionButton(
                          title: member.user.displayName,
                          isSelected: member.user.id == _targetUid,
                          onPressed: () =>
                              setState(() => _targetUid = member.user.id),
                        ),
                    ],
                  ),
                  GroupedFormContainer(
                    header: const GroupedFormCaption.header('위임 후 내 역할'),
                    children: [
                      for (final role in [UserRole.staff, UserRole.viewer])
                        TitleSelectionButton(
                          title: role.displayName,
                          isSelected: role == _myNewRole,
                          onPressed: () => setState(() => _myNewRole = role),
                        ),
                    ],
                  ),
                  GroupedFormContainer(
                    children: [
                      // 새 관리자를 골라야 누를 수 있다는 것이 보이도록 흐리게 둔다
                      Opacity(
                        opacity: target == null ? 0.4 : 1,
                        child: TextActionButton(
                          title: '관리자 위임',
                          isDestructive: true,
                          onPressed: target == null
                              ? null
                              : () => _confirm(target, _myNewRole),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        LoadingOverlay(isLoading: isWorking),
      ],
    );
  }

  void _confirm(StoreMemberInfo target, UserRole myNewRole) {
    final name = target.user.displayName;

    showCustomAlertDialog(
      context: context,
      title: '$name 님에게 관리자를 위임할까요?',
      content:
          '바로 적용되며 내 역할은 ${myNewRole.displayName}가 됩니다. '
          '되돌리려면 $name 님이 다시 위임해야 합니다.',
      confirmText: '위임',
      isDestructive: true,
      onConfirmAfterPop: () async {
        final succeeded = await ref
            .read(storeMembershipControllerProvider.notifier)
            .delegateAdmin(
              storeId: widget.storeId,
              uid: target.user.id,
              previousAdminRole: myNewRole,
            );
        if (succeeded && mounted && context.isCurrentScreen) context.pop();
      },
    );
  }
}
