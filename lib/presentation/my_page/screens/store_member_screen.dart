import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/domain/entities/store_member_info.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/context_route.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/custom_app_bar.dart';
import 'package:studio_chance/presentation/commons/widgets/app_toast.dart';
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

/// 멤버 관리 — 관리자가 점포 상세의 멤버 행을 탭하면 연다. 역할 변경과 추방을 한다.
///
/// 둘 다 성공하면 점포 상세로 돌아간다. 실패하면 이 화면에 남고, 알림은 뒤에 깔린
/// 마이페이지가 맡는다 (MyPageScreen의 리스너 주석)
class StoreMemberScreen extends ConsumerWidget {
  const StoreMemberScreen({
    super.key,
    required this.storeId,
    required this.memberUid,
  });

  final String storeId;
  final String memberUid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canManageStore = ref.watch(
      currentUserProvider.select(
        (user) => user.value?.storeInfoOf(storeId)?.canManageStore ?? false,
      ),
    );
    final (member, hasLoadFailed) = ref.watch(
      storeDetailProvider(storeId).select(
        (store) => (
          store.value?.memberInfos
              .where((member) => member.user.id == memberUid)
              .firstOrNull,
          store.value == null && store.hasError,
        ),
      ),
    );
    final isWorking = ref.watch(
      storeMembershipControllerProvider.select((s) => s.isLoading),
    );

    if (canManageStore && hasLoadFailed) {
      return Scaffold(
        backgroundColor: context.systemGroupedBackground,
        appBar: const CustomAppBar(title: '멤버'),
        body: Center(
          child: StoreLoadFailure(storeId: storeId, title: '멤버를 불러오지 못했습니다'),
        ),
      );
    }

    // 그 사이 멤버가 나갔거나, 다른 기기에서 위임·점포 삭제를 해 더는 관리할 수 없다
    if (!canManageStore || member == null || member.role == UserRole.admin) {
      return Scaffold(
        backgroundColor: context.systemGroupedBackground,
        appBar: const CustomAppBar(title: '멤버'),
        body: const Center(child: Text('이 멤버를 볼 수 없습니다')),
      );
    }

    return Stack(
      children: [
        Scaffold(
          backgroundColor: context.systemGroupedBackground,
          appBar: CustomAppBar(title: member.user.displayName),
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
                    header: const GroupedFormCaption.header('역할'),
                    children: [
                      for (final role in [UserRole.staff, UserRole.viewer])
                        TitleSelectionButton(
                          title: role.displayName,
                          description: role.displayDescription,
                          isSelected: member.role == role,
                          onPressed: () => member.role == role
                              ? context.pop()
                              : _changeRole(context, ref, member, role),
                        ),
                    ],
                  ),
                  GroupedFormContainer(
                    children: [
                      TextActionButton(
                        title: '추방',
                        isDestructive: true,
                        onPressed: () => _confirmRemove(context, ref, member),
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

  /// 역할 변경은 되돌리기 쉬워 확인 없이 바로 적용한다
  Future<void> _changeRole(
    BuildContext context,
    WidgetRef ref,
    StoreMemberInfo member,
    UserRole newRole,
  ) async {
    final succeeded = await ref
        .read(storeMembershipControllerProvider.notifier)
        .changeRole(storeId: storeId, uid: memberUid, newRole: newRole);
    if (!succeeded || !context.mounted) return;

    showAppToast(
      context,
      '${member.user.displayName} 님을 ${newRole.displayName}로 변경했습니다',
    );
    if (context.isCurrentScreen) context.pop();
  }

  void _confirmRemove(
    BuildContext context,
    WidgetRef ref,
    StoreMemberInfo member,
  ) {
    showCustomAlertDialog(
      context: context,
      title: '${member.user.displayName} 님을 추방할까요?',
      content: '추방하면 이 점포의 정보와 예약을 볼 수 없게 됩니다.',
      confirmText: '추방',
      isDestructive: true,
      onConfirmAfterPop: () async {
        final succeeded = await ref
            .read(storeMembershipControllerProvider.notifier)
            .removeMember(storeId: storeId, uid: memberUid);
        if (succeeded && context.mounted && context.isCurrentScreen) {
          context.pop();
        }
      },
    );
  }
}
