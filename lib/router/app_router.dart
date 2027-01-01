import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/presentation/commons/admin_store_registration/screens/admin_store_registration_screen.dart';
import 'package:studio_chance/presentation/commons/consent_notice/consent_notice.dart';
import 'package:studio_chance/presentation/commons/consent_notice/consent_notice_screen.dart';
import 'package:studio_chance/presentation/commons/invite_code/controllers/invite_code_verification_controller.dart';
import 'package:studio_chance/presentation/commons/invite_code/screens/invite_code_input_screen.dart';
import 'package:studio_chance/presentation/commons/invite_code/screens/invite_code_verified_screen.dart';
import 'package:studio_chance/presentation/commons/role_selection/screens/role_selection_screen.dart';
import 'package:studio_chance/presentation/commons/store_input/screens/price_days_input_screen.dart';
import 'package:studio_chance/presentation/commons/store_input/screens/price_time_input_screen.dart';
import 'package:studio_chance/presentation/commons/store_input/screens/payment_info_input_screen.dart';
import 'package:studio_chance/presentation/commons/store_input/screens/store_guide_input_screen.dart';
import 'package:studio_chance/presentation/commons/store_input/screens/store_address_input_screen.dart';
import 'package:studio_chance/presentation/commons/store_input/screens/store_color_selection_screen.dart';
import 'package:studio_chance/presentation/commons/store_input/screens/store_form_screen.dart';
import 'package:studio_chance/presentation/commons/widgets/tab_stack.dart';
import 'package:studio_chance/common/utils/crash_context.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/presentation/home/screens/confirmation_notice_screen.dart';
import 'package:studio_chance/presentation/home/screens/home_screen.dart';
import 'package:studio_chance/presentation/home/screens/payment_instruction_screen.dart';
import 'package:studio_chance/presentation/my_page/screens/account_deletion_screen.dart';
import 'package:studio_chance/presentation/my_page/screens/account_screen.dart';
import 'package:studio_chance/presentation/my_page/screens/delegate_admin_screen.dart';
import 'package:studio_chance/presentation/my_page/screens/my_page_screen.dart';
import 'package:studio_chance/presentation/my_page/screens/my_store_color_screen.dart';
import 'package:studio_chance/presentation/my_page/screens/privacy_settings_screen.dart';
import 'package:studio_chance/presentation/my_page/screens/store_alias_screen.dart';
import 'package:studio_chance/presentation/my_page/screens/store_detail_screen.dart';
import 'package:studio_chance/presentation/my_page/screens/store_memo_screen.dart';
import 'package:studio_chance/presentation/my_page/screens/store_member_screen.dart';
import 'package:studio_chance/presentation/onboarding/screens/onboarding_consent_screen.dart';
import 'package:studio_chance/presentation/onboarding/screens/onboarding_nickname_screen.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/sign_in/screens/sign_in_screen.dart';
import 'package:studio_chance/presentation/splash/screens/splash_screen.dart';
import 'package:studio_chance/presentation/stats/screens/stats_screen.dart';
import 'package:studio_chance/router/auth_listenable.dart';
import 'package:studio_chance/router/router_path.dart';

part 'app_router.g.dart';

/// 역할 선택 → 점포 등록/초대 코드 하위 라우트 (onboarding, myPage 공유)
List<GoRoute> _roleSubRoutes() => [
  GoRoute(
    path: SCRoute.adminStoreRegistration.path,
    builder: (context, state) => const AdminStoreRegistrationScreen(),
    routes: [
      // 점포 생성
      GoRoute(
        path: SCRoute.storeCreation.path,
        builder: (context, state) => const StoreFormScreen(),
        routes: _storeFormSubRoutes(),
      ),
      // 초대 코드 입력 (admin)
      GoRoute(
        path: SCRoute.inviteCodeForm.path,
        builder: (context, state) => const InviteCodeInputScreen(),
        routes: [
          GoRoute(
            path: SCRoute.inviteCodeVerified.path,
            builder: (context, state) => const InviteCodeVerifiedScreen(),
            routes: [_inviteCodeColorRoute()],
          ),
        ],
      ),
    ],
  ),
  // 초대 코드 입력 (staff, viewer)
  GoRoute(
    path: SCRoute.inviteCodeForm.path,
    builder: (context, state) => const InviteCodeInputScreen(),
    routes: [
      GoRoute(
        path: SCRoute.inviteCodeVerified.path,
        builder: (context, state) => const InviteCodeVerifiedScreen(),
        routes: [_inviteCodeColorRoute()],
      ),
    ],
  ),
];

/// 점포 폼의 하위 화면 (생성·수정 공유). 하위 화면은 `pushChild`로 현재 경로 아래에 쌓인다
List<GoRoute> _storeFormSubRoutes() => [
  GoRoute(
    path: SCRoute.storeColor.path,
    builder: (context, state) => const StoreColorSelectionScreen(),
  ),
  GoRoute(
    path: SCRoute.storeAddress.path,
    builder: (context, state) => const StoreAddressInputScreen(),
  ),
  GoRoute(
    path: SCRoute.storePaymentInfo.path,
    builder: (context, state) => const PaymentInfoInputScreen(),
    routes: [
      GoRoute(
        path: SCRoute.paymentInstruction.path,
        builder: (context, state) =>
            PaymentInstructionScreen(previewStoreToEdit: state.extra as Store?),
      ),
    ],
  ),
  GoRoute(
    path: SCRoute.storeGuide.path,
    builder: (context, state) => const StoreGuideInputScreen(),
    routes: [
      GoRoute(
        path: SCRoute.confirmationNotice.path,
        builder: (context, state) =>
            ConfirmationNoticeScreen(previewStoreToEdit: state.extra as Store?),
      ),
    ],
  ),
  GoRoute(
    path: SCRoute.storePriceDays.path,
    builder: (context, state) => const PriceDaysInputScreen(),
  ),
  GoRoute(
    path: SCRoute.storePriceTime.path,
    builder: (context, state) => const PriceTimeInputScreen(),
  ),
];

/// 가입 신청 화면의 색상 선택 — 점포 폼 색상 화면을 초대 코드 컨트롤러에 연결해 재사용
GoRoute _inviteCodeColorRoute() => GoRoute(
  path: SCRoute.storeColor.path,
  builder: (context, state) => Consumer(
    builder: (context, ref, _) {
      final provider = inviteCodeVerificationControllerProvider;
      return StoreColorSelectionScreen(
        selected: ref.watch(provider.select((s) => s.color)),
        onSelected: ref.read(provider.notifier).setColor,
      );
    },
  ),
);

/// 사용 데이터 수집 안내문 (가입 동의 화면, 개인정보 설정 공유)
GoRoute _usageDataNoticeRoute() => GoRoute(
  path: SCRoute.usageDataNotice.path,
  builder: (context, state) =>
      const ConsentNoticeScreen(notice: usageDataNotice),
);

/// 하단 탭바의 탭들. 한 번 연 탭은 다른 탭으로 옮겨도 버리지 않는다. 로그아웃하면 탭 밖의
/// 화면으로 나가므로 모두 버린다. 위젯 테스트도 이 라우트로 실제 탭 이동을 확인한다
StatefulShellRoute tabsRoute(List<GoRoute> tabs) => StatefulShellRoute(
  pageBuilder: (context, state, navigationShell) =>
      _fadePage(state: state, child: navigationShell),
  navigatorContainerBuilder: (context, navigationShell, children) =>
      TabStack(currentIndex: navigationShell.currentIndex, children: children),
  branches: [
    for (final tab in tabs) StatefulShellBranch(routes: [tab]),
  ],
);

/// 홈과 예약 모달 위에 여는 안내문 화면들
///
/// 안내문은 탭 바깥([rootNavigatorKey])에 연다. 알림을 누르면 안내문을 연 채 다른 탭으로 옮겨
/// 가는데, 홈 탭 안에 남으면 옮겨 간 탭에서 뒤로 가기가 듣지 않는다
GoRoute homeRoute({
  required GlobalKey<NavigatorState> rootNavigatorKey,
}) => GoRoute(
  path: SCRoute.home.path,
  name: SCRoute.home.name,
  pageBuilder: (context, state) =>
      _fadePage(state: state, child: const HomeScreen()),
  routes: [
    GoRoute(
      path: SCRoute.paymentInstruction.path,
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) =>
          PaymentInstructionScreen(reservation: state.extra as Reservation?),
    ),
    GoRoute(
      path: SCRoute.confirmationNotice.path,
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) =>
          ConfirmationNoticeScreen(reservation: state.extra as Reservation?),
    ),
  ],
);

/// 예약 통계. 위젯 테스트도 이 라우트로 실제 화면을 연다
GoRoute statsRoute() => GoRoute(
  path: SCRoute.stats.path,
  name: SCRoute.stats.name,
  pageBuilder: (context, state) =>
      _fadePage(state: state, child: const StatsScreen()),
);

/// 마이페이지와 그 아래 화면들. 위젯 테스트도 이 라우트로 실제 화면 이동을 확인한다
GoRoute myPageRoute() => GoRoute(
  path: SCRoute.myPage.path,
  name: SCRoute.myPage.name,
  pageBuilder: (context, state) =>
      _fadePage(state: state, child: const MyPageScreen()),
  routes: [
    // 점포 추가 — 온보딩과 동일한 역할 선택 → 등록/초대 코드 플로우 재사용
    GoRoute(
      path: SCRoute.role.path,
      builder: (context, state) => const RoleSelectionScreen(),
      routes: _roleSubRoutes(),
    ),
    // 계정 — 닉네임, 소셜 로그인 연동, 로그아웃, 계정 삭제
    GoRoute(
      path: SCRoute.account.path,
      builder: (context, state) => const AccountScreen(),
      routes: [
        // 닉네임 변경
        GoRoute(
          path: SCRoute.nickname.path,
          builder: (context, state) => const MyPageNicknameScreen(),
        ),
        // 계정 삭제 확인, 또는 막혔을 때의 안내
        GoRoute(
          path: SCRoute.accountDeletion.path,
          builder: (context, state) => AccountDeletionScreen(
            stores: state.extra as List<StoreRef>? ?? const [],
          ),
        ),
      ],
    ),
    // 개인정보 설정 — 스크린샷 전송·사용 데이터 수집 동의
    GoRoute(
      path: SCRoute.privacySettings.path,
      builder: (context, state) => const PrivacySettingsScreen(),
      routes: [
        _usageDataNoticeRoute(),
        GoRoute(
          path: SCRoute.screenshotNotice.path,
          builder: (context, state) =>
              const ConsentNoticeScreen(notice: screenshotNotice),
        ),
      ],
    ),
    // 점포 상세 — 위치는 storeDetailLocation(storeId)
    GoRoute(
      path: SCRoute.storeDetail.path,
      builder: (context, state) =>
          StoreDetailScreen(storeId: state.pathParameters['storeId']!),
      routes: [
        // 내 설정 — 점포 별명
        GoRoute(
          path: SCRoute.storeAlias.path,
          builder: (context, state) =>
              StoreAliasScreen(storeId: state.pathParameters['storeId']!),
        ),
        // 내 설정 — 점포 색상. 고르면 저장하고 바로 닫힌다
        GoRoute(
          path: SCRoute.storeColor.path,
          builder: (context, state) =>
              MyStoreColorScreen(storeId: state.pathParameters['storeId']!),
        ),
        // 내 설정 — 점포 메모
        GoRoute(
          path: SCRoute.storeMemo.path,
          builder: (context, state) =>
              StoreMemoScreen(storeId: state.pathParameters['storeId']!),
        ),
        // 멤버 — 위치는 storeMemberLocation(storeId, uid)
        GoRoute(
          path: SCRoute.storeMember.path,
          builder: (context, state) => StoreMemberScreen(
            storeId: state.pathParameters['storeId']!,
            memberUid: state.pathParameters['uid']!,
          ),
        ),
        GoRoute(
          path: SCRoute.delegateAdmin.path,
          builder: (context, state) =>
              DelegateAdminScreen(storeId: state.pathParameters['storeId']!),
        ),
      ],
    ),
  ],
);

class _UnfocusNavigatorObserver extends NavigatorObserver {
  void _unfocus() => FocusManager.instance.primaryFocus?.unfocus();

  @override
  void didPush(Route route, Route? previousRoute) => _unfocus();

  @override
  void didPop(Route route, Route? previousRoute) => _unfocus();

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) => _unfocus();
}

/// 화면을 옮길 때마다 Crashlytics에 남긴다
///
/// 실제 주소에는 점포 ID와 uid가 들어가므로 `/my-page/store/:storeId`처럼 라우트에 적은 경로를 쓴다
void logScreenChanges(GoRouter router, CrashContext crashContext) {
  String? current;
  router.routerDelegate.addListener(() {
    if (router.routerDelegate.currentConfiguration.isEmpty) return;
    final screen = router.state.fullPath;
    // 화면을 옮기지 않아도 로그인 상태 등이 바뀌면 불린다
    if (screen == null || screen == current) return;
    current = screen;
    crashContext
      ..setKey('screen', screen)
      ..log('화면 $screen');
  });
}

@riverpod
GoRouter goRouter(Ref ref) {
  final authListenable = AuthStreamListenable(ref);
  final rootNavigatorKey = GlobalKey<NavigatorState>();

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: SCRoute.splash.path,
    debugLogDiagnostics: true,
    refreshListenable: authListenable,
    observers: [_UnfocusNavigatorObserver()],
    routes: <RouteBase>[
      // 스플래시
      GoRoute(
        path: SCRoute.splash.path,
        name: SCRoute.splash.name,
        pageBuilder: (context, state) =>
            _fadePage(state: state, child: const SplashScreen()),
      ),

      // 로그인
      GoRoute(
        path: SCRoute.signIn.path,
        name: SCRoute.signIn.name,
        pageBuilder: (context, state) =>
            _fadePage(state: state, child: const SignInScreen()),
      ),

      // 하단 탭바의 홈·예약 통계·마이페이지
      tabsRoute([
        homeRoute(rootNavigatorKey: rootNavigatorKey),
        statsRoute(),
        myPageRoute(),
      ]),

      // 점포 수정 — 마이페이지와 예약 모달 위 어디서든 push로 연다 (`pushStoreEdit`)
      GoRoute(
        path: SCRoute.storeEdit.path,
        builder: (context, state) {
          final args = state.extra! as StoreEditArgs;
          return StoreFormScreen(
            storeToEdit: args.store,
            initialSpaceOptionId: args.spaceOptionId,
          );
        },
        routes: _storeFormSubRoutes(),
      ),

      // 온보딩 섹션
      GoRoute(
        path: '/onboarding',
        redirect: (context, state) {
          if (state.fullPath == '/onboarding') {
            return SCRoute.onboardingConsent.fullPath;
          }
          return null;
        },
        routes: [
          // 이용약관·사용 데이터 수집 동의 — 온보딩 시작점. 가입한 뒤 다시 동의받을 때도 연다
          GoRoute(
            path: SCRoute.onboardingConsent.path,
            name: SCRoute.onboardingConsent.name,
            pageBuilder: (context, state) =>
                _fadePage(state: state, child: const OnboardingConsentScreen()),
            routes: [_usageDataNoticeRoute()],
          ),
          // 닉네임 설정
          GoRoute(
            path: SCRoute.onboardingNickname.path,
            name: SCRoute.onboardingNickname.name,
            builder: (context, state) => const OnboardingNicknameScreen(),
          ),
          // 역할 선택 → 하위 라우트
          GoRoute(
            path: SCRoute.role.path,
            builder: (context, state) => const RoleSelectionScreen(),
            routes: _roleSubRoutes(),
          ),
        ],
      ),
    ],

    redirect: (BuildContext context, GoRouterState state) {
      // 1. AuthController의 전체 상태(AsyncValue)를 가져옴
      final authState = ref.read(appAuthControllerProvider);

      // 2. [Case 1] 로딩 중이거나 에러가 났을 때
      // 동의를 다시 받는 중이면 사용자 정보를 다시 읽는 동안에도 아래 Case 4로 계속 막는다
      if ((authState.isLoading || authState.hasError) &&
          authState.value != AppStatus.consentRequired) {
        return null; // 현재 위치(Splash) 유지
      }

      // 3. 로딩이 완료 이후 실제 데이터(AppStatus)를 꺼냄
      final status = authState.value;

      // 만약 데이터가 null이라면(예외 상황) 로그인으로 이동
      if (status == null) {
        return SCRoute.signIn.path;
      }

      final isSplash = state.matchedLocation == SCRoute.splash.path;
      final isLoggingIn = state.matchedLocation == SCRoute.signIn.path;
      final isOnboarding = state.matchedLocation.startsWith('/onboarding');

      // [Case 2] 로그인 필요
      if (status == AppStatus.unauthenticated) {
        // 이미 로그인 화면이면 유지, 아니면 로그인 화면으로 이동
        return isLoggingIn ? null : SCRoute.signIn.path;
      }

      // [Case 3] 온보딩 필요 (로그인 O, 닉네임 X)
      if (status == AppStatus.onboarding) {
        // 이미 온보딩 중이면 유지, 아니면 온보딩 시작점으로 이동
        return isOnboarding ? null : SCRoute.onboardingConsent.fullPath;
      }

      // [Case 4] 바뀐 이용약관이나 안내문에 다시 답해야 함 (ADR-0011)
      if (status == AppStatus.consentRequired) {
        // 약관에 동의하지 않는 사람이 로그아웃하거나 계정을 삭제할 수 있게 마이페이지는 열어 둔다.
        // 점포의 관리자는 먼저 마이페이지에서 위임하거나 점포를 삭제해야 계정을 삭제할 수 있다
        final isAllowed = [
          SCRoute.onboardingConsent.fullPath,
          SCRoute.myPage.fullPath,
          SCRoute.storeEdit.fullPath,
        ].any(state.matchedLocation.startsWith);
        return isAllowed ? null : SCRoute.onboardingConsent.fullPath;
      }

      // [Case 5] 인증 완료 (로그인 O, 닉네임 O)
      if (status == AppStatus.authenticated) {
        // 로그인/스플래시/온보딩 화면에 있었다면 홈으로 이동
        if (isSplash || isLoggingIn || isOnboarding) {
          return SCRoute.home.path;
        }
      }

      return null;
    },
  );
  logScreenChanges(router, ref.read(crashContextProvider));
  return router;
}

CustomTransitionPage _fadePage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurveTween(curve: Curves.easeInOut).animate(animation),
        child: child,
      );
    },
  );
}
