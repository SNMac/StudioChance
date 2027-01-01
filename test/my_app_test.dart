import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:studio_chance/my_app.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/consent_sync_controller.dart';
import 'package:studio_chance/presentation/providers/membership_sync_controller.dart';
import 'package:studio_chance/presentation/providers/notification_controller.dart';
import 'package:studio_chance/presentation/providers/usage_data_collection_controller.dart';
import 'package:studio_chance/presentation/splash/screens/splash_screen.dart';
import 'package:studio_chance/router/app_router.dart';

/// 알림 권한 요청·기기 등록을 하지 않는다
class _NoopNotificationController extends NotificationController {
  @override
  Future<void> build() async {}
}

/// Firebase가 필요한 사용자 정보를 읽지 않는다
class _NoopUsageDataCollectionController extends UsageDataCollectionController {
  @override
  Future<void> build() async {}
}

/// Firebase가 필요한 사용자 정보를 읽지 않는다
class _NoopConsentSyncController extends ConsentSyncController {
  @override
  void build() {}
}

/// Firebase가 필요한 사용자 정보를 읽지 않는다
class _NoopMembershipSyncController extends MembershipSyncController {
  @override
  void build() {}
}

void main() {
  Future<void> pumpApp(WidgetTester tester, GoRouter router) async {
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          goRouterProvider.overrideWithValue(router),
          currentUserProvider.overrideWith((ref) async => null),
          notificationControllerProvider.overrideWith(
            _NoopNotificationController.new,
          ),
          usageDataCollectionControllerProvider.overrideWith(
            _NoopUsageDataCollectionController.new,
          ),
          consentSyncControllerProvider.overrideWith(
            _NoopConsentSyncController.new,
          ),
          membershipSyncControllerProvider.overrideWith(
            _NoopMembershipSyncController.new,
          ),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  // go_router 18은 조상의 material_ui `MaterialApp`을 찾아 앱 종류를 판별한다.
  // MyApp이 다른 `MaterialApp`(flutter/material)을 쓰면 컴파일은 되지만 `builder:` 라우트가
  // 전환 애니메이션 없는 `NoTransitionPage`로 만들어진다 (#72)
  testWidgets('builder: 라우트는 플랫폼 기본 전환을 쓰는 MaterialPage로 만들어진다', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Text('홈')),
      ],
    );
    await pumpApp(tester, router);

    final route = ModalRoute.of(tester.element(find.text('홈')));
    expect(route?.settings, isA<MaterialPage<void>>());
  });

  // 스플래시는 남색 배경이라 상태 표시줄 글자를 밝게 한다. 앱바가 없는 화면은 스스로
  // 되돌리지 않으므로, 라이트 모드 로그인 화면에서 흰 배경에 흰 글자가 남을 수 있다
  for (final brightness in Brightness.values) {
    testWidgets('스플래시 다음의 앱바 없는 화면은 상태 표시줄이 테마를 따른다 (${brightness.name})', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
          GoRoute(path: '/next', builder: (_, _) => const Scaffold()),
        ],
      );
      await pumpApp(tester, router);
      expect(SystemChrome.latestStyle?.statusBarBrightness, Brightness.dark);

      router.go('/next');
      await tester.pumpAndSettle();

      final style = SystemChrome.latestStyle;
      expect(style?.statusBarBrightness, brightness);
      expect(style?.statusBarIconBrightness, isNot(brightness));
    });
  }
}
