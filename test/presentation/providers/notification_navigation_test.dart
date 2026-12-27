import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/domain/entities/push_message.dart';
import 'package:studio_chance/domain/use_cases/notification_use_case_provider.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/home/widgets/home_tab_bar.dart';
import 'package:studio_chance/presentation/my_page/widgets/pending_member_modal.dart';
import 'package:studio_chance/presentation/providers/notification_controller.dart';
import 'package:studio_chance/router/app_router.dart';

import '../../helpers/fake_entities.dart';
import '../../helpers/fake_notification_use_case.dart';
import '../my_page/my_page_test_harness.dart';

void main() {
  testWidgets('홈에 확인 창이 떠 있어도 가입 신청 알림을 누르면 마이페이지에 승인 대기 모달만 연다', (
    tester,
  ) async {
    final useCase = FakeNotificationUseCase();
    addTearDown(useCase.dispose);
    final harness = MyPageHarness(user: fakeUser, initialLocation: '/home');
    when(() => harness.storeUseCase.getStore(any()))
        .thenAnswer((_) async => right(fakeStore));
    await tester.pumpWidget(
      harness.build(
        overrides: [
          goRouterProvider.overrideWith((ref) => harness.router),
          notificationUseCaseProvider.overrideWith((ref) => useCase),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final home = tester.element(find.byType(HomeTabBar));
    final subscription = ProviderScope.containerOf(home)
        .listen(notificationControllerProvider, (_, _) {});
    addTearDown(subscription.close);
    await tester.pumpAndSettle();
    showCustomAlertDialog(context: home, title: '예약을 삭제할까요?');
    await tester.pumpAndSettle();

    useCase.emitOpenedAppMessage(
      const PushMessage(type: 'joinRequest', data: {'storeId': 'store-1'}),
    );
    await tester.pumpAndSettle();

    expect(find.text('예약을 삭제할까요?'), findsNothing);
    expect(find.byType(PendingMemberModal), findsOneWidget);
    expect(harness.router.state.uri.path, '/my-page');
  });
}
