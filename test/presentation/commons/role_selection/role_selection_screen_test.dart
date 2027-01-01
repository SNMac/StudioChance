import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/admin_store_registration/screens/admin_store_registration_screen.dart';
import 'package:studio_chance/presentation/commons/invite_code/screens/invite_code_input_screen.dart';
import 'package:studio_chance/presentation/commons/role_selection/screens/role_selection_screen.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

import '../../../helpers/fake_entities.dart';
import '../../my_page/my_page_test_harness.dart';

void main() {
  Future<void> tapAndConfirm(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
  }

  group('마이페이지 점포 추가', () {
    Future<void> openRoleSelection(WidgetTester tester) async {
      final harness = MyPageHarness(
        user: fakeUser,
        initialLocation: '/my-page/role',
      );
      await tester.pumpWidget(harness.build());
      await tester.pumpAndSettle();
    }

    testWidgets("'나중에 설정'을 확인하면 홈으로 간다", (tester) async {
      await openRoleSelection(tester);

      await tapAndConfirm(tester, '나중에 설정');

      expect(find.text('홈 화면'), findsOneWidget);
      expect(find.byType(RoleSelectionScreen), findsNothing);
    });

    // 가입 신청으로는 관리자가 될 수 없어 신청이 항상 거부된다
    testWidgets('관리자를 고르면 점포 생성만 할 수 있다', (tester) async {
      await openRoleSelection(tester);

      await tester.tap(find.text('관리자'));
      await tester.pumpAndSettle();
      await tapAndConfirm(tester, '다음');

      expect(find.byType(AdminStoreRegistrationScreen), findsOneWidget);
      expect(find.text('점포 생성'), findsOneWidget);
      expect(find.text('초대 코드 입력'), findsNothing);
    });

    testWidgets('스태프를 고르면 초대 코드 입력으로 간다', (tester) async {
      await openRoleSelection(tester);

      await tester.tap(find.text('스태프'));
      await tester.pumpAndSettle();
      await tapAndConfirm(tester, '다음');

      expect(find.byType(InviteCodeInputScreen), findsOneWidget);
    });
  });

  testWidgets("온보딩에서는 '나중에 설정'을 확인하면 사용자 정보만 다시 읽고 이동은 redirect에 맡긴다", (
    tester,
  ) async {
    var userReadCount = 0;
    final router = GoRouter(
      initialLocation: '/onboarding/role',
      routes: [
        GoRoute(
          path: '/onboarding/role',
          builder: (_, _) => Consumer(
            builder: (_, ref, _) {
              ref.watch(currentUserProvider);
              return const RoleSelectionScreen();
            },
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((ref) async {
            userReadCount++;
            return fakeUser;
          }),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tapAndConfirm(tester, '나중에 설정');

    expect(tester.takeException(), isNull);
    expect(userReadCount, 2);
    expect(find.byType(RoleSelectionScreen), findsOneWidget);
  });
}
