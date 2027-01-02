import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/store_deletion_formatter.dart';
import 'package:studio_chance/presentation/commons/nickname_input/screens/nickname_save_screen.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/error_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_caption.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_navigation_button.dart';
import 'package:studio_chance/presentation/commons/widgets/loading_overlay.dart';
import 'package:studio_chance/presentation/commons/widgets/safe_area_with_padding.dart';
import 'package:studio_chance/presentation/commons/widgets/tab_stack.dart';
import 'package:studio_chance/presentation/home/widgets/home_tab_bar.dart';
import 'package:studio_chance/presentation/my_page/widgets/app_info_section.dart';
import 'package:studio_chance/presentation/my_page/widgets/pending_member_badge.dart';
import 'package:studio_chance/presentation/my_page/widgets/row_text_button.dart';
import 'package:studio_chance/presentation/commons/widgets/store_color_dot.dart';
import 'package:studio_chance/presentation/onboarding/controllers/onboarding_nickname_controller.dart';
import 'package:studio_chance/presentation/providers/account_deletion_controller.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/consent_controller.dart';
import 'package:studio_chance/presentation/providers/server_clock_offset_provider.dart';
import 'package:studio_chance/presentation/providers/invite_code_controller.dart';
import 'package:studio_chance/presentation/providers/my_store_settings_controller.dart';
import 'package:studio_chance/presentation/providers/pending_member_controller.dart';
import 'package:studio_chance/presentation/providers/sign_out_controller.dart';
import 'package:studio_chance/presentation/providers/social_account_controller.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';
import 'package:studio_chance/presentation/providers/store_membership_controller.dart';
import 'package:studio_chance/router/router_path.dart';

/// 마이페이지 — 프로필, 내 점포, 문의·리뷰, 버전·개인정보 설정·라이선스.
///
/// 점포별 기능(점포 정보 수정·승인 대기·멤버 관리·나가기·삭제)은 점포 행을 탭해
/// 여는 점포 상세 화면에, 닉네임 변경·소셜 로그인 연동·로그아웃·계정 삭제는 프로필을 탭해
/// 여는 계정 화면에 있다.
class MyPageScreen extends ConsumerWidget {
  const MyPageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final isWorking = ref.watch(
      storeMembershipControllerProvider.select((s) => s.isLoading),
    );

    // 마이페이지와 그 아래 화면(계정·닉네임·계정 삭제·개인정보 설정·점포 상세·위임·내 설정, 승인 대기 모달)의 실패를 여기서
    // 한 번만 알린다. 마이페이지는 /my-page 아래 화면이 열려 있는 동안 그 뒤에서 계속
    // mounted 상태라, 아래 화면도 같은 컨트롤러를 들으면 다이얼로그가 두 번 뜬다.
    // 다른 탭으로 옮겨도 남아 있어 처리하던 일이 실패하면 그 탭 위에 알린다.
    // 동의는 홈의 예약 모달에서도 저장하고 실패도 그쪽이 알리므로, 이 탭이 보일 때만 듣는다.
    // 모달은 사용자가 먼저 닫아 버릴 수 있어 모달 쪽 리스너는 결과를 놓칠 수 있다.
    for (final provider in [
      signOutControllerProvider,
      socialAccountControllerProvider,
      storeMembershipControllerProvider,
      myStoreSettingsControllerProvider,
      pendingMemberFailureProvider,
      inviteCodeControllerProvider,
      if (TabScope.isActiveOf(context)) consentControllerProvider,
      onboardingNicknameControllerProvider,
    ]) {
      ref.listen(provider, (_, next) {
        next.whenOrNull(error: (e, _) => showErrorDialog(context, e));
      });
    }
    ref.listen(accountDeletionControllerProvider, (_, next) {
      next.whenOrNull(
        error: (e, _) {
          // 삭제 직전에 막히면 계정 삭제 화면이 그 점포를 안내한다
          if (e is StoreAdminHandoverRequiredException) return;
          showErrorDialog(context, e);
        },
      );
    });

    return Stack(
      children: [
        Scaffold(
          backgroundColor: context.systemGroupedBackground,
          // 앱바를 두지 않는다 — 위치는 하단 탭바가 보여주고, 맨 위 프로필 카드가
          // 머리글 역할을 한다 (홈 화면도 제목 없이 시작한다)
          bottomNavigationBar: const HomeTabBar(),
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
                  _ProfileHeader(
                    user: user,
                    onPressed: () => context.push(SCRoute.account.fullPath),
                  ),

                  GroupedFormContainer(
                    header: const GroupedFormCaption.header('내 점포'),
                    children: [
                      for (final info in user?.storeInfos ?? <UserStoreInfo>[])
                        info.isPending
                            ? _PendingStoreRow(
                                info: info,
                                onCancel: () => _confirmCancelJoinRequest(
                                  context,
                                  ref,
                                  info,
                                ),
                              )
                            : _StoreRow(
                                key: ValueKey(info.id),
                                info: info,
                                onPressed: () =>
                                    context.push(storeDetailLocation(info.id)),
                              ),
                      TitleNavigationButton(
                        title: '점포 추가',
                        onPressed: () => SCRoute.role.pushChild(context),
                      ),
                    ],
                  ),

                  const AppInfoSection(),
                ],
              ),
            ),
          ),
        ),
        // 신청 취소를 처리하는 동안 (점포 상세의 액션은 그 화면이 따로 보여준다)
        LoadingOverlay(isLoading: isWorking),
      ],
    );
  }

  void _confirmCancelJoinRequest(
    BuildContext context,
    WidgetRef ref,
    UserStoreInfo info,
  ) {
    showCustomAlertDialog(
      context: context,
      title: '${info.displayName} 가입 신청을 취소할까요?',
      content: '취소한 뒤에도 초대 코드로 다시 신청할 수 있습니다.',
      cancelText: '닫기',
      confirmText: '신청 취소',
      isDestructive: true,
      onConfirmAfterPop: () => ref
          .read(storeMembershipControllerProvider.notifier)
          .cancelJoinRequest(info.id),
    );
  }
}

/// 닉네임(크게)과 이메일. 탭하면 계정 화면을 연다
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user, required this.onPressed});

  final User? user;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.secondarySystemGroupedBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: CupertinoButton(
        padding: const EdgeInsets.all(16),
        onPressed: onPressed,
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    user?.nickname ?? '',
                    style: textTheme.headlineSmall?.copyWith(
                      color: context.label,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    user?.email ?? '',
                    style: textTheme.labelLarge?.copyWith(
                      color: context.secondaryLabel,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(
              CupertinoIcons.chevron_forward,
              size: 18,
              color: context.tertiaryLabel,
            ),
          ],
        ),
      ),
    );
  }
}

/// 멤버인 점포 행. 관리자 점포는 승인 대기 인원을 배지로 보여준다
class _StoreRow extends ConsumerStatefulWidget {
  const _StoreRow({super.key, required this.info, required this.onPressed});

  final UserStoreInfo info;
  final VoidCallback onPressed;

  @override
  ConsumerState<_StoreRow> createState() => _StoreRowState();
}

class _StoreRowState extends ConsumerState<_StoreRow> {
  /// 마지막으로 조회한 승인 대기 인원. 탭에 다시 들어와 새로 조회하는 동안 보여준다
  int _waitingCount = 0;

  @override
  Widget build(BuildContext context) {
    final _StoreRow(:info, :onPressed) = widget;
    final isTabActive = TabScope.isActiveOf(context);
    final isAdmin = info.role == UserRole.admin;
    final deletionDeadline = info.deletionDeadline;

    // 삭제 예정 점포는 역할 대신 남은 기간을 보여준다. 승인 대기 명단은 점포 삭제 때
    // 비웠으므로 대기 인원도 조회하지 않는다 (ADR-0007)
    if (deletionDeadline != null) {
      return TitleNavigationButton(
        title: info.displayName,
        titleLeading: StoreColorDot(color: info.color),
        content:
            '${deletionDeadline.remainingUntilDeletion(serverCorrectedNow(ref))} 삭제',
        contentColor: context.systemRed,
        isChangeable: true,
        prioritizeContent: true,
        onPressed: onPressed,
      );
    }

    // 관리자인 점포만 대기 인원을 조회한다 (불필요한 Firestore 읽기 방지).
    // 다른 탭을 보는 동안에는 구독을 놓아 조회한 점포를 버린다. 붙잡고 있으면 홈에서 여는
    // 안내문이 예전 점포 정보를 보여주고, 다시 들어와도 새 가입 신청이 보이지 않는다
    if (isAdmin && isTabActive) {
      final store = ref.watch(storeDetailProvider(info.id)).asData;
      if (store != null) {
        _waitingCount = store.value?.waitingMemberInfos.length ?? 0;
      }
    }
    final waitingCount = isAdmin ? _waitingCount : 0;

    return TitleNavigationButton(
      title: info.displayName,
      titleLeading: StoreColorDot(color: info.color),
      content: info.role.displayName,
      isChangeable: true,
      prioritizeContent: true,
      trailing: waitingCount > 0
          ? PendingMemberBadge(count: waitingCount)
          : null,
      onPressed: onPressed,
    );
  }
}

/// 승인 대기 점포 행. 멤버가 아니라 점포를 읽을 수 없으므로 상세 화면이 없고,
/// '신청 취소' 버튼만 동작한다
class _PendingStoreRow extends StatelessWidget {
  const _PendingStoreRow({required this.info, required this.onCancel});

  final UserStoreInfo info;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return TitleNavigationButton(
      title: info.displayName,
      titleLeading: StoreColorDot(color: info.color),
      content: '승인 대기',
      isChangeable: true,
      prioritizeContent: true,
      showChevron: false,
      trailing: RowTextButton(label: '신청 취소', onPressed: onCancel),
    );
  }
}

/// 마이페이지 닉네임 변경 화면 — 온보딩과 동일한 폼을 재사용한다.
class MyPageNicknameScreen extends ConsumerWidget {
  const MyPageNicknameScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nickname = ref.watch(
      currentUserProvider.select((user) => user.value?.nickname),
    );

    return NicknameSaveScreen(
      initialNickname: nickname,
      title: '닉네임 변경',
      refreshCurrentUser: true,
      // 저장 실패는 뒤에 있는 마이페이지가 알린다. 저장하는 동안 이 화면을 떠났을 수 있다
      onSaved: () => context.pop(),
    );
  }
}
