import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

enum SCRoute {
  // ---------------------------------------------------------------------------
  // 최상위 라우트
  // ---------------------------------------------------------------------------
  splash,
  signIn,
  home,
  stats,
  myPage,
  storeEdit,

  // ---------------------------------------------------------------------------
  // 마이페이지 전용 (점포 상세와 멤버 화면은 경로에 ID가 들어가므로 아래 *Location 함수로 이동)
  // ---------------------------------------------------------------------------
  account,
  storeDetail,
  storeAlias,
  storeMemo,
  storeMember,
  delegateAdmin,
  accountDeletion,
  privacySettings,

  // ---------------------------------------------------------------------------
  // 온보딩 전용
  // ---------------------------------------------------------------------------
  onboardingConsent,
  onboardingNickname,

  // ---------------------------------------------------------------------------
  // 공유 라우트 (onboarding, myPage 등 여러 컨텍스트에서 재사용)
  // - 이동 시 fullPath 대신 pushChild(context) 사용
  // ---------------------------------------------------------------------------
  nickname,
  role,
  adminStoreRegistration,
  storeCreation,
  storeColor,
  storeAddress,
  storePriceDays,
  storePriceTime,
  inviteCodeForm,
  inviteCodeVerified,
  storePaymentInfo,
  paymentInstruction,
  storeGuide,
  confirmationNotice,
  usageDataNotice,
  screenshotNotice;

  /// [정의용] GoRoute path (상대 경로)
  String get path {
    switch (this) {
      case SCRoute.splash:
        return '/splash';
      case SCRoute.signIn:
        return '/sign-in';

      case SCRoute.home:
        return '/home';
      case SCRoute.stats:
        return '/stats';
      case SCRoute.myPage:
        return '/my-page';
      case SCRoute.storeEdit:
        return '/store-edit';

      case SCRoute.account:
        return 'account';
      case SCRoute.storeDetail:
        return 'store/:storeId';
      case SCRoute.storeAlias:
        return 'alias';
      case SCRoute.storeMemo:
        return 'memo';
      case SCRoute.storeMember:
        return 'member/:uid';
      case SCRoute.delegateAdmin:
        return 'delegate';
      case SCRoute.accountDeletion:
        return 'account-deletion';
      case SCRoute.privacySettings:
        return 'privacy-settings';

      case SCRoute.onboardingConsent:
        return 'consent';
      case SCRoute.onboardingNickname:
        return 'nickname';

      case SCRoute.nickname:
        return 'nickname';
      case SCRoute.role:
        return 'role';
      case SCRoute.adminStoreRegistration:
        return 'admin-store-registration';
      case SCRoute.storeCreation:
        return 'store-creation';
      case SCRoute.storeColor:
        return 'color';
      case SCRoute.storeAddress:
        return 'address';
      case SCRoute.storePriceDays:
        return 'price-days';
      case SCRoute.storePriceTime:
        return 'price-time';
      case SCRoute.inviteCodeForm:
        return 'invite-code-form';
      case SCRoute.inviteCodeVerified:
        return 'invite-code-verified';
      case SCRoute.storePaymentInfo:
        return 'payment-info';
      case SCRoute.paymentInstruction:
        return 'payment-instruction';
      case SCRoute.storeGuide:
        return 'guide';
      case SCRoute.confirmationNotice:
        return 'confirmation-notice';
      case SCRoute.usageDataNotice:
        return 'usage-data-notice';
      case SCRoute.screenshotNotice:
        return 'screenshot-notice';
    }
  }

  /// [이동용] 절대 경로 — 최상위 및 온보딩 전용 라우트만 사용
  /// 공유 라우트는 `pushChild` 를 사용할 것
  String get fullPath {
    switch (this) {
      case SCRoute.splash:
        return '/splash';
      case SCRoute.signIn:
        return '/sign-in';

      case SCRoute.home:
        return '/home';
      case SCRoute.stats:
        return '/stats';
      case SCRoute.myPage:
        return '/my-page';
      case SCRoute.storeEdit:
        return '/store-edit';

      case SCRoute.onboardingConsent:
        return '/onboarding/consent';
      case SCRoute.onboardingNickname:
        return '/onboarding/nickname';

      case SCRoute.account:
        return '/my-page/account';
      case SCRoute.accountDeletion:
        return '/my-page/account/account-deletion';
      case SCRoute.privacySettings:
        return '/my-page/privacy-settings';

      default:
        throw UnsupportedError(
          '$name 은 공유 라우트입니다. fullPath 대신 pushChild(context) 를 사용하세요.',
        );
    }
  }

  /// 현재 위치의 하위 경로로 push
  void pushChild(BuildContext context, {Object? extra}) {
    final currentPath = GoRouterState.of(context).uri.path;
    context.push('$currentPath/$path', extra: extra);
  }
}

/// 점포 상세 화면 위치 — 마이페이지 아래에 쌓이므로 뒤로 가면 마이페이지가 나온다
String storeDetailLocation(String storeId) =>
    '${SCRoute.myPage.path}/'
    '${SCRoute.storeDetail.path.replaceFirst(':storeId', storeId)}';

/// 멤버 화면 위치 — 점포 상세 아래에 쌓인다
String storeMemberLocation(String storeId, String uid) =>
    '${storeDetailLocation(storeId)}/'
    '${SCRoute.storeMember.path.replaceFirst(':uid', uid)}';
