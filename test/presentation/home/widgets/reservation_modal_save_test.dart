import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/domain/entities/holiday_calendar.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/use_cases/holiday_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/reservation_use_case_provider.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_create_modal.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_detail_modal.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/home_reservation_actions_controller.dart';

import '../../../helpers/fake_entities.dart';
import '../../../helpers/mocks.dart';

/// 예약 모달이 저장·삭제 결과를 기다렸다가 닫히는지 확인한다.
/// 오프라인에서는 저장할 수 없으므로 실패해도 입력한 내용이 남아야 한다.
void main() {
  /// 서버가 저장·삭제를 받아들였는지
  late Completer<bool> result;
  late MockReservationUseCase reservationUseCase;

  setUpAll(() => registerFallbackValue(FakeReservation()));

  Future<void> openModal(
    WidgetTester tester,
    void Function(
      BuildContext context,
      HomeReservationActionsController actions,
    )
    open,
  ) async {
    // setUp에서 만들면 테스트의 가짜 시계 밖에서 완료되어 화면이 바뀌지 않는다
    result = Completer<bool>();
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final holidayUseCase = MockHolidayUseCase();
    when(() => holidayUseCase.getHolidayCalendar(years: any(named: 'years')))
        .thenAnswer((_) async => right(const HolidayCalendar()));
    reservationUseCase = MockReservationUseCase();
    when(
      () => reservationUseCase.getReservationCountByCustomer(
        storeId: any(named: 'storeId'),
        customerName: any(named: 'customerName'),
        customerPhone: any(named: 'customerPhone'),
      ),
    ).thenAnswer((_) async => right(1));
    Future<Either<Exception, T>> respond<T>(T value) async =>
        await result.future ? right(value) : left(Exception('저장 실패'));
    when(
      () => reservationUseCase.createReservation(
        reservation: any(named: 'reservation'),
      ),
    ).thenAnswer((_) => respond(fakeReservation));
    when(
      () => reservationUseCase.updateReservation(
        original: any(named: 'original'),
        reservation: any(named: 'reservation'),
        applyCurrentPrice: any(named: 'applyCurrentPrice'),
      ),
    ).thenAnswer((_) => respond<void>(null));
    when(
      () => reservationUseCase.deleteReservation(
        storeId: any(named: 'storeId'),
        reservationId: any(named: 'reservationId'),
      ),
    ).thenAnswer((_) => respond<void>(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith(
            (ref) async =>
                fakeUserWithStores([fakeReservation.storeSummary.id]),
          ),
          holidayUseCaseProvider.overrideWithValue(holidayUseCase),
          reservationUseCaseProvider.overrideWithValue(reservationUseCase),
        ],
        // 공용 다이얼로그가 GoRouter로 닫힌다
        child: MaterialApp.router(
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => Consumer(
                  builder: (context, ref, _) {
                    ref.watch(currentUserProvider);
                    // 홈 화면처럼 모달 뒤에서 계속 듣는다
                    ref.listen(
                      homeReservationActionsControllerProvider,
                      (_, _) {},
                    );
                    return TextButton(
                      onPressed: () => open(
                        context,
                        ref.read(
                          homeReservationActionsControllerProvider.notifier,
                        ),
                      ),
                      child: const Text('열기'),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
  }

  group('예약 등록', () {
    Future<void> openAndSave(WidgetTester tester) async {
      await openModal(
        tester,
        (context, actions) => showReservationCreateModal(
          context,
          fakeReservation,
          initialSpaceOptions: fakeStore.spaceOptions,
          onSaved: actions.createReservation,
        ),
      );
      await tester.enterText(find.text('홍길동'), '김철수');
      await tester.pump();
      await tester.tap(find.text('저장'));
      await tester.pump();
    }

    testWidgets('저장에 성공하면 닫힌다', (tester) async {
      await openAndSave(tester);
      expect(find.text('예약 등록'), findsOneWidget);

      result.complete(true);
      await tester.pumpAndSettle();

      expect(find.text('예약 등록'), findsNothing);
    });

    testWidgets('저장에 실패하면 입력한 내용을 그대로 두고 다시 저장할 수 있다', (tester) async {
      await openAndSave(tester);
      result.complete(false);
      await tester.pumpAndSettle();
      expect(find.text('김철수'), findsOneWidget);

      result = Completer<bool>()..complete(true);
      await tester.tap(find.text('저장'));
      await tester.pumpAndSettle();

      expect(find.text('예약 등록'), findsNothing);
    });

    testWidgets('저장을 연달아 눌러도 한 번만 만들고, 끝날 때까지 닫히지 않는다', (tester) async {
      await openModal(
        tester,
        (context, actions) => showReservationCreateModal(
          context,
          fakeReservation,
          initialSpaceOptions: fakeStore.spaceOptions,
          onSaved: actions.createReservation,
        ),
      );
      await tester.tap(find.text('저장'));
      await tester.tap(find.text('저장'));
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('예약 등록'), findsOneWidget);
      result.complete(true);
      await tester.pumpAndSettle();

      expect(find.text('예약 등록'), findsNothing);
      verify(
        () => reservationUseCase.createReservation(
          reservation: any(named: 'reservation'),
        ),
      ).called(1);
    });

    testWidgets('저장하는 동안에는 뒤로 가기로 닫히지 않는다', (tester) async {
      await openAndSave(tester);
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('예약 등록'), findsOneWidget);

      result.complete(true);
      await tester.pumpAndSettle();
      expect(find.text('열기'), findsOneWidget);
      expect(find.text('예약 등록'), findsNothing);
    });
  });

  group('예약 수정', () {
    Future<void> openForEdit(WidgetTester tester) async {
      await openModal(
        tester,
        (context, actions) => showReservationDetailModal(
          context,
          fakeReservation,
          initialSpaceOptions: fakeStore.spaceOptions,
          onSaved: (updated, {required original, required applyCurrentPrice}) =>
              actions.updateReservation(
                updated,
                original: original,
                applyCurrentPrice: applyCurrentPrice,
              ),
          onDeleted: actions.deleteReservation,
        ),
      );
      await tester.tap(find.text('편집'));
      await tester.pumpAndSettle();
    }

    Future<void> editAndComplete(WidgetTester tester) async {
      await openForEdit(tester);
      await tester.enterText(find.widgetWithText(TextField, '홍길동'), '김철수');
      await tester.pump();
      await tester.tap(find.text('완료'));
      await tester.pump();
    }

    Future<void> delete(WidgetTester tester) async {
      await openForEdit(tester);
      await tester.ensureVisible(find.text('예약 삭제'));
      await tester.tap(find.text('예약 삭제'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('삭제'));
      await tester.pump(const Duration(milliseconds: 500));
    }

    testWidgets('저장에 성공하면 예약 정보로 돌아간다', (tester) async {
      await editAndComplete(tester);
      expect(find.text('예약 수정'), findsOneWidget);

      result.complete(true);
      await tester.pumpAndSettle();

      expect(find.text('예약 정보'), findsOneWidget);
      expect(find.text('김철수'), findsWidgets);
    });

    // 마지막으로 저장한 값이 아니면 내가 고친 것을 다른 멤버가 고친 것으로 잘못 안다
    testWidgets('한 창에서 다시 고치면 방금 저장한 예약을 고치기 전 예약으로 넘긴다', (tester) async {
      await editAndComplete(tester);
      result.complete(true);
      await tester.pumpAndSettle();

      await tester.tap(find.text('편집'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, '김철수'), '박민수');
      await tester.pump();
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      final originals = verify(
        () => reservationUseCase.updateReservation(
          original: captureAny(named: 'original'),
          reservation: any(named: 'reservation'),
          applyCurrentPrice: any(named: 'applyCurrentPrice'),
        ),
      ).captured.cast<Reservation>();
      expect(originals.map((r) => r.customerName), ['홍길동', '김철수']);
    });

    testWidgets('저장에 실패하면 고친 내용을 둔 채 편집에 머물고, 취소하면 저장된 값으로 돌아간다', (
      tester,
    ) async {
      await editAndComplete(tester);
      result.complete(false);
      await tester.pumpAndSettle();
      expect(find.text('예약 수정'), findsOneWidget);
      expect(find.widgetWithText(TextField, '김철수'), findsOneWidget);

      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();

      expect(find.text('예약 정보'), findsOneWidget);
      expect(find.text('홍길동'), findsWidgets);
      expect(find.text('김철수'), findsNothing);
    });

    testWidgets('삭제에 성공하면 닫힌다', (tester) async {
      await delete(tester);
      expect(find.text('예약 수정'), findsOneWidget);

      result.complete(true);
      await tester.pumpAndSettle();

      expect(find.text('예약 수정'), findsNothing);
    });

    testWidgets('삭제에 실패하면 닫히지 않는다', (tester) async {
      await delete(tester);
      result.complete(false);
      await tester.pumpAndSettle();

      expect(find.text('예약 수정'), findsOneWidget);
    });
  });
}
