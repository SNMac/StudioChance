import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/common/enums/weekday.dart';
import 'package:studio_chance/common/exceptions/reservation_exceptions.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/domain/entities/day_group.dart';
import 'package:studio_chance/domain/entities/headcount_rule.dart';
import 'package:studio_chance/domain/entities/holiday_calendar.dart';
import 'package:studio_chance/domain/entities/price_setting.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/reservation_ocr_result.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/entities/store_member_info.dart';
import 'package:studio_chance/domain/entities/store_summary.dart';
import 'package:studio_chance/domain/entities/time_slot.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/use_cases/holiday_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/reservation_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/memo_text_field.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_text_field.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_create_modal.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_detail_modal.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/home_reservation_actions_controller.dart';
import 'package:studio_chance/presentation/providers/reservation_ocr_controller.dart';

import '../../../helpers/fake_entities.dart';
import '../../../helpers/mocks.dart';

/// 사진을 고르고 분석하는 대신 분석을 마친 결과를 바로 낸다
class _FakeOcrController extends ReservationOcrController {
  void startAnalyzing() => state = const AsyncLoading();
  void emit(ReservationOcrResult result) => state = AsyncData(result);
}

/// 예약 모달이 저장·삭제 결과를 기다렸다가 닫히는지, 시간이 겹치는 예약이 있으면 묻는지 확인한다.
/// 오프라인에서는 저장할 수 없으므로 실패해도 입력한 내용이 남아야 한다.
void main() {
  /// 서버가 저장·삭제를 받아들였는지
  late Completer<bool> result;
  late MockReservationUseCase reservationUseCase;

  /// 있으면 겹쳐도 저장하기로 하기 전에는 저장하지 않는다
  ReservationOverlapException? overlap;

  /// 있으면 이것이 끝날 때까지 겹치는 예약을 확인한다
  Completer<void>? checkingOverlap;

  /// 있으면 화면이 보낸 예약 대신 이것을 저장한다 — 저장할 때 요금을 다시 계산한 것
  Reservation Function(Reservation sent)? savedAs;

  /// 화면이 마지막으로 저장을 요청한 예약
  Reservation? sentReservation;

  /// 점포마다 공간 목록을 받는 요청. 요청할 때마다 하나씩 늘어난다
  late Map<String, List<Completer<List<SpaceOption>?>>> spaceRequests;

  setUp(() {
    overlap = null;
    checkingOverlap = null;
    savedAs = null;
    sentReservation = null;
    spaceRequests = {};
  });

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
    Future<Either<Exception, T>> save<T>(Invocation invocation, T value) async {
      sentReservation = invocation.namedArguments[#reservation] as Reservation;
      final overlapException = overlap;
      if (overlapException != null &&
          invocation.namedArguments[#allowOverlap] == false) {
        await checkingOverlap?.future;
        return left(overlapException);
      }
      return respond(value);
    }

    final storeUseCase = MockStoreUseCase();
    when(() => storeUseCase.getSpaceOptions(any()))
        .thenAnswer((invocation) async {
          final request = Completer<List<SpaceOption>?>();
          final storeId = invocation.positionalArguments.single as String;
          spaceRequests.putIfAbsent(storeId, () => []).add(request);
          return right(await request.future);
        });
    when(
      () => reservationUseCase.createReservation(
        reservation: any(named: 'reservation'),
        allowOverlap: any(named: 'allowOverlap'),
      ),
    ).thenAnswer((invocation) => save(invocation, fakeReservation));
    when(
      () => reservationUseCase.updateReservation(
        original: any(named: 'original'),
        reservation: any(named: 'reservation'),
        applyCurrentPrice: any(named: 'applyCurrentPrice'),
        allowOverlap: any(named: 'allowOverlap'),
      ),
    ).thenAnswer((invocation) {
      final sent = invocation.namedArguments[#reservation] as Reservation;
      return save(invocation, savedAs?.call(sent) ?? sent);
    });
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
          storeUseCaseProvider.overrideWithValue(storeUseCase),
          reservationOcrControllerProvider.overrideWith(_FakeOcrController.new),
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

  const overlapTitle = '예약 시간이 겹칩니다';

  /// 겹치는 예약이 있을 때 뜨는 창의 버튼. 예약 창에도 '저장'·'취소'가 있어 창 안에서 찾는다
  Future<void> tapInDialog(WidgetTester tester, String text) async {
    await tester.tap(
      find.descendant(
        of: find.bySubtype<AlertDialog>(),
        matching: find.text(text),
      ),
    );
    await tester.pumpAndSettle();
  }

  const ocrAlertTitle = '자동 입력 확인 필요';

  final otherStore = StoreSummary(
    id: 'other-store',
    name: '다른 점포',
    color: fakeStoreSummary.color,
  );
  SpaceOption space(String id) => SpaceOption(
    id: id,
    name: id,
    priceSetting: fakeStore.spaceOptions.first.priceSetting,
  );

  /// 금요일 요금이 시간당 [price]원인 공간. fakeReservation은 금요일 2시간, 할인 5,000원이다
  SpaceOption hourlySpace(int price) => SpaceOption(
    id: '1홀',
    name: '1홀',
    priceSetting: PriceSetting(
      dayGroups: [
        DayGroup(
          days: [Weekday.friday],
          headcountRule: const HeadcountRule(
            headcountBase: 10,
            headcountExtraPrice: 0,
            isHeadcountHourly: false,
            isHeadcountPerPerson: false,
          ),
          timeSlots: [
            TimeSlot(
              isAllDay: false,
              startTime: 0,
              endTime: 1440,
              price: price,
              isHourly: true,
              isPerPerson: false,
            ),
          ],
        ),
      ],
    ),
  );

  _FakeOcrController ocrController(WidgetTester tester) =>
      ProviderScope.containerOf(
        tester.element(find.text('열기', skipOffstage: false)),
      ).read(reservationOcrControllerProvider.notifier) as _FakeOcrController;

  /// 자동 입력 결과를 예약 창에 넣는다. 따로 넘기지 않으면 일시·점포·공간은 읽지 못한 것이다
  Future<void> readScreenshot(
    WidgetTester tester, {
    String? customerName = '김철수',
    String? customerPhone = '01012345678',
    int? headCount = 2,
    String? storeName,
    String? spaceName,
    DateTime? startTime,
    DateTime? endTime,
    bool? isAllDay,
    String? memo,
  }) async {
    ocrController(tester).emit(
      ReservationOcrResult(
        customerName: customerName,
        customerPhone: customerPhone,
        headCount: headCount,
        storeName: storeName,
        spaceName: spaceName,
        startTime: startTime,
        endTime: endTime,
        isAllDay: isAllDay,
        memo: memo,
      ),
    );
    await tester.pumpAndSettle();
  }

  /// 포커스에 따라 글이 달라지므로 제목으로 찾는다
  final adjustmentField = find.descendant(
    of: find.widgetWithText(TitleTextField, '추가 요금/할인'),
    matching: find.byType(TextField),
  );

  final confirmDialog = find.bySubtype<AlertDialog>();

  /// 예약 창을 닫으려는 동작. 취소 버튼은 창마다 하는 일이 달라 넣지 않는다
  final dismissals = <String, Future<void> Function(WidgetTester)>{
    '뒤로 가기': (tester) async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    },
    '바깥을 눌러 닫기': (tester) async {
      await tester.tapAt(const Offset(200, 10));
      await tester.pumpAndSettle();
    },
  };

  /// 예약 창 위로 누를 수 있는 바깥을 남긴다. 창을 열기 전에 부른다
  void leaveSpaceAboveModal(WidgetTester tester) =>
      tester.view.padding = const FakeViewPadding(top: 50);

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
      expect(confirmDialog, findsNothing);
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

    testWidgets('시간이 겹치는 예약이 있으면 묻고, 저장을 누르면 저장하고 닫힌다', (tester) async {
      overlap = ReservationOverlapException(
        customerName: '김예약',
        overlapCount: 1,
      );
      await openAndSave(tester);
      await tester.pumpAndSettle();
      expect(find.text(overlapTitle), findsOneWidget);

      result.complete(true);
      await tapInDialog(tester, '저장');

      expect(find.text('예약 등록'), findsNothing);
    });

    testWidgets('겹치는 예약이 있어 저장하지 않기로 하면 입력한 내용이 남고, 다시 저장하면 한 번 더 묻는다', (
      tester,
    ) async {
      overlap = ReservationOverlapException(
        customerName: '김예약',
        overlapCount: 1,
      );
      await openAndSave(tester);
      await tester.pumpAndSettle();
      await tapInDialog(tester, '취소');
      expect(find.text(overlapTitle), findsNothing);
      expect(find.text('김철수'), findsOneWidget);

      // 무시된 두 번째 호출이 앞서 물었던 오류를 읽고 창을 하나 더 띄우면 안 된다
      final checking = checkingOverlap = Completer<void>();
      await tester.tap(find.text('저장'));
      await tester.tap(find.text('저장'));
      checking.complete();
      await tester.pumpAndSettle();

      expect(find.text(overlapTitle), findsOneWidget);
      verifyNever(
        () => reservationUseCase.createReservation(
          reservation: any(named: 'reservation'),
          allowOverlap: true,
        ),
      );
    });

    group('공간 목록을 받지 않았을 때', () {
      Future<void> open(WidgetTester tester) => openModal(
        tester,
        (context, actions) => showReservationCreateModal(
          context,
          fakeReservation,
          availableStores: [fakeStoreSummary, otherStore],
          onSaved: actions.createReservation,
        ),
      );

      List<Reservation> savedReservations() => verify(
        () => reservationUseCase.createReservation(
          reservation: captureAny(named: 'reservation'),
          allowOverlap: any(named: 'allowOverlap'),
        ),
      ).captured.cast<Reservation>();

      void verifyNotSaved() => verifyNever(
        () => reservationUseCase.createReservation(
          reservation: any(named: 'reservation'),
          allowOverlap: any(named: 'allowOverlap'),
        ),
      );

      testWidgets('받을 때까지 저장할 수 없고, 받으면 첫 번째 공간으로 저장한다', (tester) async {
        await open(tester);
        await tester.tap(find.text('저장'));
        await tester.pumpAndSettle();
        verifyNotSaved();

        spaceRequests[fakeStoreSummary.id]!.single.complete([space('A홀')]);
        result.complete(true);
        await tester.pumpAndSettle();
        await tester.tap(find.text('저장'));
        await tester.pumpAndSettle();

        expect(savedReservations().single.spaceOptionId, 'A홀');
      });

      testWidgets('받지 못하면 저장할 수 없고, 다시 불러와 저장할 수 있다', (tester) async {
        await open(tester);
        spaceRequests[fakeStoreSummary.id]!.single.complete(null);
        await tester.pumpAndSettle();
        await tapInDialog(tester, '확인');
        await tester.tap(find.text('저장'));
        await tester.pumpAndSettle();
        verifyNotSaved();

        await tester.tap(find.text('다시 불러오기'));
        await tester.pump();
        spaceRequests[fakeStoreSummary.id]!.last.complete([space('A홀')]);
        result.complete(true);
        await tester.pumpAndSettle();
        await tester.tap(find.text('저장'));
        await tester.pumpAndSettle();

        expect(savedReservations().single.spaceOptionId, 'A홀');
      });

      testWidgets('점포를 바꾼 뒤 도착한 이전 점포의 공간으로는 저장하지 않는다', (tester) async {
        await open(tester);
        await tester.tap(find.text(fakeStoreSummary.name));
        await tester.pumpAndSettle();
        await tester.tap(find.text(otherStore.name));
        await tester.pumpAndSettle();

        spaceRequests[fakeStoreSummary.id]!.single.complete([space('A홀')]);
        await tester.pumpAndSettle();
        await tester.tap(find.text('저장'));
        await tester.pumpAndSettle();
        verifyNotSaved();

        spaceRequests[otherStore.id]!.single.complete([space('B홀')]);
        result.complete(true);
        await tester.pumpAndSettle();
        await tester.tap(find.text('저장'));
        await tester.pumpAndSettle();

        final reservation = savedReservations().single;
        expect(reservation.storeSummary.id, otherStore.id);
        expect(reservation.spaceOptionId, 'B홀');
      });

      testWidgets('자동 입력한 점포의 목록을 받지 못해도, 다시 불러오면 읽은 공간을 고르고 확인할 항목을 알린다', (
        tester,
      ) async {
        await open(tester);
        await readScreenshot(
          tester,
          storeName: otherStore.name,
          spaceName: 'B2홀',
        );
        spaceRequests[otherStore.id]!.single.complete(null);
        await tester.pumpAndSettle();
        await tapInDialog(tester, '확인');

        await tester.tap(find.text('다시 불러오기'));
        await tester.pump();
        spaceRequests[otherStore.id]!.last.complete([
          space('B1홀'),
          space('B2홀'),
        ]);
        result.complete(true);
        await tester.pumpAndSettle();
        expect(find.text(ocrAlertTitle), findsOneWidget);
        expect(find.textContaining('시작 시간'), findsOneWidget);
        await tapInDialog(tester, '확인');
        await tester.tap(find.text('저장'));
        await tester.pumpAndSettle();

        expect(savedReservations().single.spaceOptionId, 'B2홀');
      });

      testWidgets('이미 받지 못한 상태에서 자동 입력하면 다시 불러와 읽은 공간을 고른다', (tester) async {
        await open(tester);
        spaceRequests[fakeStoreSummary.id]!.single.complete(null);
        await tester.pumpAndSettle();
        await tapInDialog(tester, '확인');

        await readScreenshot(tester, storeName: '모르는 점포', spaceName: 'A2홀');
        expect(spaceRequests[fakeStoreSummary.id], hasLength(2));
        spaceRequests[fakeStoreSummary.id]!.last.complete([
          space('A1홀'),
          space('A2홀'),
        ]);
        result.complete(true);
        await tester.pumpAndSettle();
        await tapInDialog(tester, '확인');
        await tester.tap(find.text('저장'));
        await tester.pumpAndSettle();

        expect(savedReservations().single.spaceOptionId, 'A2홀');
      });

      testWidgets('자동 입력한 점포를 바꾸면 읽은 공간은 버리고, 확인할 항목은 새 점포의 목록을 받은 뒤 알린다', (
        tester,
      ) async {
        await open(tester);
        await readScreenshot(
          tester,
          storeName: otherStore.name,
          spaceName: '2홀',
        );
        await tester.tap(find.text(otherStore.name));
        await tester.pumpAndSettle();
        await tester.tap(find.text(fakeStoreSummary.name));
        await tester.pumpAndSettle();

        spaceRequests[otherStore.id]!.single.complete([space('2홀')]);
        await tester.pumpAndSettle();
        expect(find.text(ocrAlertTitle), findsNothing);

        spaceRequests[fakeStoreSummary.id]!.last.complete([
          space('1홀'),
          space('2홀'),
        ]);
        result.complete(true);
        await tester.pumpAndSettle();
        expect(find.text(ocrAlertTitle), findsOneWidget);
        expect(find.textContaining('시작 시간'), findsOneWidget);
        await tapInDialog(tester, '확인');
        await tester.tap(find.text('저장'));
        await tester.pumpAndSettle();

        final reservation = savedReservations().single;
        expect(reservation.storeSummary.id, fakeStoreSummary.id);
        expect(reservation.spaceOptionId, '1홀');
      });
    });

    testWidgets('하루종일로 자동 입력하면 읽은 시각 대신 그날 하루 전체로 저장한다', (tester) async {
      await openModal(
        tester,
        (context, actions) => showReservationCreateModal(
          context,
          fakeReservation,
          initialSpaceOptions: fakeStore.spaceOptions,
          onSaved: actions.createReservation,
        ),
      );
      await readScreenshot(
        tester,
        startTime: DateTime(2026, 5, 24, 9),
        endTime: DateTime(2026, 5, 24, 22),
        isAllDay: true,
      );
      result.complete(true);
      await tester.tap(find.text('저장'));
      await tester.pumpAndSettle();

      final saved =
          verify(
                () => reservationUseCase.createReservation(
                  reservation: captureAny(named: 'reservation'),
                  allowOverlap: any(named: 'allowOverlap'),
                ),
              ).captured.single
              as Reservation;
      expect(saved.isAllDay, isTrue);
      expect(saved.startTime, DateTime(2026, 5, 24));
      expect(saved.endTime, DateTime(2026, 5, 25));
    });

    testWidgets('이미 고른 점포의 스크린샷을 읽으면 고른 공간을 그대로 둔다', (tester) async {
      await openModal(
        tester,
        (context, actions) => showReservationCreateModal(
          context,
          fakeReservation.copyWith(spaceOptionId: '2홀'),
          availableStores: [fakeStoreSummary, otherStore],
          initialSpaceOptions: [space('1홀'), space('2홀')],
          onSaved: actions.createReservation,
        ),
      );
      await readScreenshot(
        tester,
        storeName: fakeStoreSummary.name,
        startTime: DateTime(2026, 5, 24, 9),
        endTime: DateTime(2026, 5, 24, 22),
      );
      result.complete(true);
      await tester.tap(find.text('저장'));
      await tester.pumpAndSettle();

      final saved =
          verify(
                () => reservationUseCase.createReservation(
                  reservation: captureAny(named: 'reservation'),
                  allowOverlap: any(named: 'allowOverlap'),
                ),
              ).captured.single
              as Reservation;
      expect(saved.spaceOptionId, '2홀');
    });

    testWidgets('이미 고른 점포를 다시 골라도 고른 공간이 남고 공간 목록을 다시 받지 않는다', (tester) async {
      await openModal(
        tester,
        (context, actions) => showReservationCreateModal(
          context,
          fakeReservation.copyWith(spaceOptionId: '2홀'),
          availableStores: [fakeStoreSummary, otherStore],
          initialSpaceOptions: [space('1홀'), space('2홀')],
          onSaved: actions.createReservation,
        ),
      );
      await tester.tap(find.text(fakeStoreSummary.name));
      await tester.pumpAndSettle();
      await tester.tap(find.text(fakeStoreSummary.name).last);
      await tester.pumpAndSettle();

      expect(spaceRequests, isEmpty);
      expect(find.text('2홀'), findsOneWidget);
    });

    testWidgets('키보드가 올라오면 포커스한 마지막 입력칸이 키보드 위에 보인다', (tester) async {
      await openModal(
        tester,
        (context, actions) => showReservationCreateModal(
          context,
          fakeReservation,
          initialSpaceOptions: fakeStore.spaceOptions,
          onSaved: actions.createReservation,
        ),
      );
      final field = adjustmentField;
      const keyboardHeight = 800.0;
      final keyboardTop = tester.view.physicalSize.height - keyboardHeight;
      expect(tester.getRect(field).top, greaterThan(keyboardTop));
      await tester.tap(field);
      tester.view.viewInsets = const FakeViewPadding(bottom: keyboardHeight);
      await tester.pumpAndSettle();

      expect(tester.getRect(field).bottom, lessThanOrEqualTo(keyboardTop));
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

    group('닫으려 할 때', () {
      Future<void> open(WidgetTester tester) async {
        leaveSpaceAboveModal(tester);
        await openModal(
          tester,
          (context, actions) => showReservationCreateModal(
            context,
            fakeReservation,
            initialSpaceOptions: [space('1홀'), space('2홀')],
            onSaved: actions.createReservation,
          ),
        );
      }

      Future<void> cancel(WidgetTester tester) async {
        await tester.tap(find.text('취소'));
        await tester.pumpAndSettle();
      }

      for (final MapEntry(key: way, value: close) in {
        '취소 버튼': cancel,
        ...dismissals,
      }.entries) {
        testWidgets('$way — 바꾼 것이 없으면 묻지 않고 닫는다', (tester) async {
          await open(tester);

          await close(tester);

          expect(confirmDialog, findsNothing);
          expect(find.text('예약 등록'), findsNothing);
        });

        testWidgets('$way — 입력했으면 묻고, 계속하면 입력이 남고 확인하면 닫는다', (tester) async {
          await open(tester);
          await tester.enterText(find.text('홍길동'), '김철수');
          await tester.pump();

          await close(tester);
          expect(find.text('예약 등록을 취소할까요?'), findsOneWidget);
          await tapInDialog(tester, '취소');
          expect(confirmDialog, findsNothing);
          expect(find.text('김철수'), findsOneWidget);

          await close(tester);
          await tapInDialog(tester, '확인');
          expect(confirmDialog, findsNothing);
          expect(find.text('예약 등록'), findsNothing);
          expect(find.text('열기'), findsOneWidget);
        });
      }

      for (final (what, change)
          in <(String, Future<void> Function(WidgetTester))>[
            ('메모를 쓰면', (tester) => tester.enterText(find.text('주차 필요'), '')),
            (
              '자동 입력하면',
              (tester) => readScreenshot(
                tester,
                startTime: DateTime(2026, 5, 24, 9),
                endTime: DateTime(2026, 5, 24, 22),
              ),
            ),
            (
              '공간을 바꾸면',
              (tester) async {
                await tester.tap(find.text('1홀'));
                await tester.pumpAndSettle();
                await tester.tap(find.text('2홀'));
              },
            ),
          ]) {
        testWidgets('$what 바꾼 것으로 본다', (tester) async {
          await open(tester);
          await change(tester);
          await tester.pumpAndSettle();

          await cancel(tester);

          expect(find.text('예약 등록을 취소할까요?'), findsOneWidget);
        });
      }

      testWidgets('공간 목록을 받아 첫 번째 공간이 저절로 골라진 것은 바꾼 것으로 보지 않는다', (
        tester,
      ) async {
        await openModal(
          tester,
          (context, actions) => showReservationCreateModal(
            context,
            fakeReservation,
            onSaved: actions.createReservation,
          ),
        );
        spaceRequests[fakeStoreSummary.id]!.single.complete([space('1홀')]);
        await tester.pumpAndSettle();
        expect(find.text('1홀'), findsOneWidget);

        await cancel(tester);

        expect(confirmDialog, findsNothing);
        expect(find.text('예약 등록'), findsNothing);
      });
    });

    testWidgets('저장하는 동안에는 뒤로 가기로 닫히지 않는다', (tester) async {
      await openAndSave(tester);
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('예약 등록'), findsOneWidget);
      expect(confirmDialog, findsNothing);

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
          onSaved:
              (
                updated, {
                required original,
                required applyCurrentPrice,
                required allowOverlap,
              }) => actions.updateReservation(
                updated,
                original: original,
                applyCurrentPrice: applyCurrentPrice,
                allowOverlap: allowOverlap,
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
      expect(confirmDialog, findsNothing);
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
      await tapInDialog(tester, '확인');

      expect(find.text('예약 정보'), findsOneWidget);
      expect(find.text('홍길동'), findsWidgets);
      expect(find.text('김철수'), findsNothing);
    });

    testWidgets('시간이 겹치는 예약이 있으면 묻고, 저장을 누르면 저장하고 예약 정보로 돌아간다', (tester) async {
      overlap = ReservationOverlapException(
        customerName: '김예약',
        overlapCount: 1,
      );
      await editAndComplete(tester);
      await tester.pumpAndSettle();
      expect(find.text(overlapTitle), findsOneWidget);

      result.complete(true);
      await tapInDialog(tester, '저장');

      expect(find.text('예약 정보'), findsOneWidget);
      expect(find.text('김철수'), findsWidgets);
    });

    testWidgets('겹치는 예약이 있어 저장하지 않기로 하면 고친 내용을 둔 채 편집에 머문다', (tester) async {
      overlap = ReservationOverlapException(
        customerName: '김예약',
        overlapCount: 1,
      );
      await editAndComplete(tester);
      await tester.pumpAndSettle();
      await tapInDialog(tester, '취소');

      expect(find.text('예약 수정'), findsOneWidget);
      expect(find.widgetWithText(TextField, '김철수'), findsOneWidget);
      verifyNever(
        () => reservationUseCase.updateReservation(
          original: any(named: 'original'),
          reservation: any(named: 'reservation'),
          applyCurrentPrice: any(named: 'applyCurrentPrice'),
          allowOverlap: true,
        ),
      );
    });

    /// 공간 목록이 [initialSpaceOptions]인 채로 예약을 고친다. null이면 창이 직접 받는다
    Future<void> openWithSpaces(
      WidgetTester tester, {
      Reservation? reservation,
      List<SpaceOption>? initialSpaceOptions,
    }) async {
      await openModal(
        tester,
        (context, actions) => showReservationDetailModal(
          context,
          reservation ?? fakeReservation,
          availableStores: [fakeStoreSummary, otherStore],
          initialSpaceOptions: initialSpaceOptions,
          onSaved:
              (
                updated, {
                required original,
                required applyCurrentPrice,
                required allowOverlap,
              }) => actions.updateReservation(
                updated,
                original: original,
                allowOverlap: allowOverlap,
              ),
          onDeleted: actions.deleteReservation,
        ),
      );
    }

    Future<void> edit(WidgetTester tester) async {
      await tester.tap(find.text('편집'));
      await tester.pumpAndSettle();
    }

    Reservation savedReservation() =>
        verify(
              () => reservationUseCase.updateReservation(
                original: any(named: 'original'),
                reservation: captureAny(named: 'reservation'),
                applyCurrentPrice: any(named: 'applyCurrentPrice'),
                allowOverlap: any(named: 'allowOverlap'),
              ),
            ).captured.single
            as Reservation;

    // 미국 동부의 서머타임 전환일로 하루가 23시간이다.
    // `TZ=America/New_York fvm flutter test <이 파일>`로 확인한다
    testWidgets('예약 정보는 하루종일 예약이 서머타임 전환일에 끝나도 마지막으로 쓰는 날을 보여준다', (
      tester,
    ) async {
      await openWithSpaces(
        tester,
        reservation: fakeReservation.copyWith(
          startTime: DateTime(2027, 3, 12),
          endTime: DateTime(2027, 3, 15),
          isAllDay: true,
        ),
        initialSpaceOptions: fakeStore.spaceOptions,
      );

      expect(find.text('2027. 03. 12. (금)'), findsOneWidget);
      expect(find.text('2027. 03. 14. (일)'), findsOneWidget);
    });

    group('작성자', () {
      Reservation writtenBy(User user) => fakeReservation.copyWith(
        writer: StoreMemberInfo(user: user, role: UserRole.staff),
      );

      testWidgets('예약 정보에 작성자의 닉네임을 보여준다', (tester) async {
        await openWithSpaces(
          tester,
          reservation: writtenBy(fakeUser.copyWith(nickname: '지수')),
          initialSpaceOptions: fakeStore.spaceOptions,
        );

        expect(find.text('작성자'), findsOneWidget);
        expect(find.text('지수'), findsOneWidget);
      });

      testWidgets('계정을 삭제한 사람이 작성했으면 닉네임 뒤에 삭제된 계정이라고 알린다', (tester) async {
        await openWithSpaces(
          tester,
          reservation: writtenBy(
            fakeUser.copyWith(nickname: '지수', isDeleted: true),
          ),
          initialSpaceOptions: fakeStore.spaceOptions,
        );

        expect(find.text('지수 (삭제된 계정)'), findsOneWidget);
      });

      testWidgets('작성자의 닉네임이 남아 있지 않으면 삭제된 계정이라고만 보여준다', (tester) async {
        await openWithSpaces(
          tester,
          reservation: writtenBy(
            fakeUser.copyWith(name: '', nickname: null, isDeleted: true),
          ),
          initialSpaceOptions: fakeStore.spaceOptions,
        );

        expect(find.text('삭제된 계정'), findsOneWidget);
      });

      // 다른 점포로 옮기면 옮긴 사람이 작성자가 된다
      testWidgets('저장하면서 작성자가 바뀌면 바뀐 작성자를 보여준다', (tester) async {
        savedAs = (sent) => sent.copyWith(
          writer: StoreMemberInfo(
            user: fakeUser.copyWith(nickname: '민수'),
            role: UserRole.staff,
          ),
        );
        await openWithSpaces(
          tester,
          reservation: writtenBy(fakeUser.copyWith(nickname: '지수')),
          initialSpaceOptions: fakeStore.spaceOptions,
        );
        await edit(tester);
        result.complete(true);
        await tester.tap(find.text('완료'));
        await tester.pumpAndSettle();

        expect(find.text('민수'), findsOneWidget);
        expect(find.text('지수'), findsNothing);
      });
    });

    group('요금', () {
      // 입금 안내문과 통계는 저장된 금액을 쓴다
      testWidgets('볼 때는 다시 계산하지 않고 저장된 금액을 보여주고, 편집하면 다시 계산한다', (tester) async {
        // 요금표가 저장되지 않은 예약이라 편집하면 현재 요금으로 계산한다
        await openWithSpaces(tester, initialSpaceOptions: [hourlySpace(10000)]);
        expect(find.text('45,000원'), findsOneWidget);

        await edit(tester);
        expect(find.text('15,000원'), findsOneWidget);

        await tester.tap(find.text('취소'));
        await tester.pumpAndSettle();
        expect(find.text('45,000원'), findsOneWidget);
      });

      testWidgets('저장된 금액의 계산 내역을 보여줄 수 없으면 현재 요금의 내역 대신 이유를 보여준다', (
        tester,
      ) async {
        await openWithSpaces(tester, initialSpaceOptions: [hourlySpace(10000)]);

        await tester.tap(find.text('요금'));
        await tester.pumpAndSettle();

        expect(find.textContaining('계산 내역이 남아 있지 않아'), findsOneWidget);
        expect(find.text('20,000원'), findsNothing);
      });

      testWidgets('저장된 요금표가 있으면 볼 때 그 요금표의 계산 내역을 보여준다', (tester) async {
        await openWithSpaces(
          tester,
          reservation: fakeReservation.copyWith(
            spaceOptionId: '1홀',
            priceSetting: hourlySpace(25000).priceSetting,
          ),
          initialSpaceOptions: [hourlySpace(10000)],
        );

        await tester.tap(find.text('요금'));
        await tester.pumpAndSettle();

        expect(find.text('예약 당시 요금 기준'), findsOneWidget);
      });

      testWidgets('창을 연 뒤 점포 요금이 바뀌었으면, 저장한 뒤 실제로 저장된 금액을 보여주고 공간 목록을 다시 받는다', (
        tester,
      ) async {
        savedAs = (sent) => sent.copyWith(
          priceSetting: hourlySpace(30000).priceSetting,
          calculatedPrice: 60000,
          totalPrice: 55000,
        );
        await openWithSpaces(tester, initialSpaceOptions: [hourlySpace(10000)]);
        await edit(tester);
        result.complete(true);
        await tester.tap(find.text('완료'));
        await tester.pumpAndSettle();
        expect(find.text('55,000원'), findsOneWidget);

        spaceRequests[fakeStoreSummary.id]!.single.complete([
          hourlySpace(30000),
        ]);
        await tester.pumpAndSettle();
        await edit(tester);

        expect(find.text('55,000원'), findsOneWidget);
        expect(find.textContaining('현재 요금 적용'), findsNothing);
      });

      testWidgets('저장된 요금표를 유지한 저장이면 공간 목록을 다시 받지 않는다', (tester) async {
        await openWithSpaces(
          tester,
          reservation: fakeReservation.copyWith(
            spaceOptionId: '1홀',
            priceSetting: hourlySpace(25000).priceSetting,
          ),
          initialSpaceOptions: [hourlySpace(10000)],
        );
        await edit(tester);
        result.complete(true);
        await tester.tap(find.text('완료'));
        await tester.pumpAndSettle();

        expect(find.text('45,000원'), findsOneWidget);
        expect(spaceRequests, isEmpty);
      });
    });

    testWidgets('공간 목록을 받지 못하면 저장할 수 없고, 다시 불러와 저장할 수 있다', (tester) async {
      await openWithSpaces(tester);
      spaceRequests[fakeStoreSummary.id]!.single.complete(null);
      await tester.pumpAndSettle();
      await edit(tester);
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();
      expect(find.text('예약 수정'), findsOneWidget);

      await tester.tap(find.text('다시 불러오기'));
      await tester.pump();
      spaceRequests[fakeStoreSummary.id]!.last.complete(fakeStore.spaceOptions);
      result.complete(true);
      await tester.pumpAndSettle();
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      expect(find.text('예약 정보'), findsOneWidget);
    });

    testWidgets('하루종일로 자동 입력하면 읽은 시각 대신 그날 하루 전체로 저장한다', (tester) async {
      await openWithSpaces(tester, initialSpaceOptions: fakeStore.spaceOptions);
      await edit(tester);
      // 퇴실을 읽지 못하면 고치기 전 예약의 퇴실(5월 1일)이 아니라 입실한 날까지로 본다
      await readScreenshot(
        tester,
        startTime: DateTime(2026, 4, 24, 9),
        isAllDay: true,
      );
      result.complete(true);
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      final saved = savedReservation();
      expect(saved.isAllDay, isTrue);
      expect(saved.startTime, DateTime(2026, 4, 24));
      expect(saved.endTime, DateTime(2026, 4, 25));
    });

    testWidgets('이미 고른 점포의 스크린샷을 읽으면 고른 공간을 그대로 둔다', (tester) async {
      await openWithSpaces(
        tester,
        reservation: fakeReservation.copyWith(spaceOptionId: '2홀'),
        initialSpaceOptions: [space('1홀'), space('2홀')],
      );
      await edit(tester);
      await readScreenshot(
        tester,
        storeName: fakeStoreSummary.name,
        startTime: DateTime(2026, 5, 24, 9),
        endTime: DateTime(2026, 5, 24, 22),
      );
      expect(find.text(ocrAlertTitle), findsNothing);
      result.complete(true);
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      expect(savedReservation().spaceOptionId, '2홀');
    });

    // 저장하면 예약이 그 점포로 옮겨진다
    testWidgets('다른 점포의 스크린샷을 읽으면 점포를 바꾸고 확인하라고 알린다', (tester) async {
      await openWithSpaces(tester, initialSpaceOptions: [space('1홀')]);
      await edit(tester);
      await readScreenshot(
        tester,
        storeName: otherStore.name,
        startTime: DateTime(2026, 5, 24, 9),
        endTime: DateTime(2026, 5, 24, 22),
      );
      spaceRequests[otherStore.id]!.single.complete([space('B홀')]);
      await tester.pumpAndSettle();

      expect(find.text(otherStore.name), findsOneWidget);
      expect(find.text('다음 항목을 직접 확인해 주세요:\n점포'), findsOneWidget);
    });

    testWidgets('스크린샷을 분석하는 동안 편집을 취소하면 분석을 중단하고 결과를 넣지 않는다', (tester) async {
      await openForEdit(tester);
      ocrController(tester).startAnalyzing();
      await tester.pumpAndSettle();
      expect(find.text('분석 중...'), findsOneWidget);

      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(
        ProviderScope.containerOf(tester.element(find.text('예약 정보')))
            .read(reservationOcrControllerProvider)
            .isLoading,
        isFalse,
      );
      await readScreenshot(tester);

      expect(find.text(ocrAlertTitle), findsNothing);
      expect(find.text('홍길동'), findsOneWidget);
      expect(find.text('김철수'), findsNothing);
    });

    testWidgets('분석하는 동안 고친 것이 있으면 취소를 확인한 뒤에야 분석을 중단한다', (tester) async {
      await openForEdit(tester);
      await tester.enterText(find.widgetWithText(TextField, '홍길동'), '박민수');
      ocrController(tester).startAnalyzing();
      await tester.pumpAndSettle();

      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      await tapInDialog(tester, '취소');
      expect(find.text('분석 중...'), findsOneWidget);

      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      await tapInDialog(tester, '확인');
      expect(
        ProviderScope.containerOf(tester.element(find.text('예약 정보')))
            .read(reservationOcrControllerProvider)
            .isLoading,
        isFalse,
      );
    });

    group('편집 중 닫으려 할 때', () {
      Future<void> open(WidgetTester tester) async {
        leaveSpaceAboveModal(tester);
        await openForEdit(tester);
      }

      Future<void> cancel(WidgetTester tester) async {
        await tester.tap(find.text('취소'));
        await tester.pumpAndSettle();
      }

      testWidgets('취소 버튼 — 바꾼 것이 없으면 묻지 않고 예약 정보로 돌아간다', (tester) async {
        await open(tester);

        await cancel(tester);

        expect(confirmDialog, findsNothing);
        expect(find.text('예약 정보'), findsOneWidget);
      });

      testWidgets('취소 버튼 — 고쳤으면 묻고, 계속하면 입력이 남고 확인하면 저장된 값으로 돌아간다', (
        tester,
      ) async {
        await open(tester);
        await tester.enterText(find.widgetWithText(TextField, '홍길동'), '김철수');
        await tester.pump();

        await cancel(tester);
        expect(find.text('예약 수정을 취소할까요?'), findsOneWidget);
        await tapInDialog(tester, '취소');
        expect(find.text('예약 수정'), findsOneWidget);
        expect(find.widgetWithText(TextField, '김철수'), findsOneWidget);

        await cancel(tester);
        await tapInDialog(tester, '확인');
        expect(confirmDialog, findsNothing);
        expect(find.text('예약 정보'), findsOneWidget);
        expect(find.text('홍길동'), findsOneWidget);
        expect(tester.testTextInput.isVisible, isFalse);
        expect(find.text('김철수'), findsNothing);
      });

      for (final MapEntry(key: way, value: close) in dismissals.entries) {
        testWidgets('$way — 바꾼 것이 없으면 묻지 않고 창을 닫는다', (tester) async {
          await open(tester);

          await close(tester);

          expect(confirmDialog, findsNothing);
          expect(find.text('예약 수정'), findsNothing);
        });

        testWidgets('$way — 고쳤으면 묻고, 계속하면 입력이 남고 확인하면 창을 닫는다', (tester) async {
          await open(tester);
          await tester.enterText(find.widgetWithText(TextField, '홍길동'), '김철수');
          await tester.pump();

          await close(tester);
          expect(find.text('예약 수정을 취소할까요?'), findsOneWidget);
          await tapInDialog(tester, '취소');
          expect(find.widgetWithText(TextField, '김철수'), findsOneWidget);

          await close(tester);
          await tapInDialog(tester, '확인');
          expect(confirmDialog, findsNothing);
          expect(find.text('예약 수정'), findsNothing);
          expect(find.text('예약 정보'), findsNothing);
          expect(find.text('열기'), findsOneWidget);
        });
      }

      testWidgets('고친 채로 삭제하면 묻지 않고 닫는다', (tester) async {
        await open(tester);
        await tester.enterText(find.widgetWithText(TextField, '홍길동'), '김철수');
        await tester.ensureVisible(find.text('예약 삭제'));
        await tester.tap(find.text('예약 삭제'));
        await tester.pumpAndSettle();
        result.complete(true);
        await tapInDialog(tester, '삭제');

        expect(confirmDialog, findsNothing);
        expect(find.text('예약 수정'), findsNothing);
      });

      // 저장할 때 다듬는 값을 그대로 비교하면 고치지 않아도 바뀐 것으로 본다
      testWidgets('저장한 뒤 다시 편집해 고치지 않고 취소하면 묻지 않는다', (tester) async {
        await open(tester);
        await tester.enterText(find.widgetWithText(TextField, '홍길동'), '김철수 ');
        await tester.pump();
        result.complete(true);
        await tester.tap(find.text('완료'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('편집'));
        await tester.pumpAndSettle();

        await cancel(tester);

        expect(confirmDialog, findsNothing);
        expect(find.text('예약 정보'), findsOneWidget);
      });

      testWidgets('현재 요금 적용을 누른 것도 바꾼 것으로 본다', (tester) async {
        await openWithSpaces(
          tester,
          reservation: fakeReservation.copyWith(
            spaceOptionId: '1홀',
            priceSetting: hourlySpace(25000).priceSetting,
          ),
          initialSpaceOptions: [hourlySpace(10000)],
        );
        await edit(tester);
        await tester.tap(find.text('현재 요금 적용 (20,000원)'));
        await tester.pumpAndSettle();

        await cancel(tester);

        expect(find.text('예약 수정을 취소할까요?'), findsOneWidget);
      });
    });

    testWidgets('추가 요금/할인의 부호는 맨 앞에만 들어간다', (tester) async {
      await openForEdit(tester);
      await tester.enterText(
        find.widgetWithText(TextField, '-5,000원'),
        '-3000-',
      );
      await tester.pump();
      result.complete(true);
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      expect(savedReservation().priceAdjustment, -3000);
    });

    testWidgets('열 때 공간 목록이 비어 있어도 다시 불러올 수 있다', (tester) async {
      await openWithSpaces(tester, initialSpaceOptions: []);
      await edit(tester);

      await tester.tap(find.text('다시 불러오기'));
      await tester.pump();
      spaceRequests[fakeStoreSummary.id]!.single.complete([space('1홀')]);
      await tester.pumpAndSettle();

      expect(find.text('다시 불러오기'), findsNothing);
    });

    testWidgets('자동 입력한 점포의 공간 목록을 받는 사이 취소하면 예약의 공간이 그대로다', (tester) async {
      final spaces = [space('1홀'), space('2홀')];
      await openWithSpaces(
        tester,
        reservation: fakeReservation.copyWith(spaceOptionId: '1홀'),
        initialSpaceOptions: spaces,
      );
      await edit(tester);
      await readScreenshot(tester, storeName: otherStore.name, spaceName: '2홀');
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      await tapInDialog(tester, '확인');
      spaceRequests[otherStore.id]!.single.complete([space('2홀')]);
      spaceRequests[fakeStoreSummary.id]!.single.complete(spaces);
      result.complete(true);
      await tester.pumpAndSettle();
      expect(find.text(ocrAlertTitle), findsNothing);

      await edit(tester);
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      final saved = savedReservation();
      expect(saved.storeSummary.id, fakeStoreSummary.id);
      expect(saved.spaceOptionId, '1홀');
    });

    testWidgets('자동 입력한 점포의 목록을 받지 못해도, 다시 불러오면 읽은 공간을 고르고 확인할 항목을 알린다', (
      tester,
    ) async {
      await openWithSpaces(tester, initialSpaceOptions: [space('1홀')]);
      await edit(tester);
      await readScreenshot(
        tester,
        storeName: otherStore.name,
        spaceName: 'B2홀',
      );
      spaceRequests[otherStore.id]!.single.complete(null);
      await tester.pumpAndSettle();

      await tester.tap(find.text('다시 불러오기'));
      await tester.pump();
      spaceRequests[otherStore.id]!.last.complete([space('B1홀'), space('B2홀')]);
      result.complete(true);
      await tester.pumpAndSettle();
      expect(find.text(ocrAlertTitle), findsOneWidget);
      expect(find.textContaining('시작 시간'), findsOneWidget);
      await tapInDialog(tester, '확인');
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      expect(savedReservation().spaceOptionId, 'B2홀');
    });

    testWidgets('자동 입력한 점포를 바꾸면 읽은 공간은 버리고, 확인할 항목은 새 점포의 목록을 받은 뒤 알린다', (
      tester,
    ) async {
      final spaces = [space('1홀'), space('2홀')];
      await openWithSpaces(tester, initialSpaceOptions: spaces);
      await edit(tester);
      await readScreenshot(tester, storeName: otherStore.name, spaceName: '2홀');
      await tester.tap(find.text(otherStore.name));
      await tester.pumpAndSettle();
      await tester.tap(find.text(fakeStoreSummary.name));
      await tester.pumpAndSettle();
      await tapInDialog(tester, '변경');
      spaceRequests[otherStore.id]!.single.complete([space('2홀')]);
      await tester.pumpAndSettle();
      expect(find.text(ocrAlertTitle), findsNothing);

      spaceRequests[fakeStoreSummary.id]!.last.complete(spaces);
      result.complete(true);
      await tester.pumpAndSettle();
      expect(find.textContaining('시작 시간'), findsOneWidget);
      await tapInDialog(tester, '확인');
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      expect(savedReservation().spaceOptionId, '1홀');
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

  // 달력에서 볼 수 없는 날짜에 예약이 저장되면 찾을 수 없다
  for (final (name, saveLabel, open) in [
    (
      '예약 등록',
      '저장',
      (
        WidgetTester tester,
        Reservation reservation, {
        List<SpaceOption>? spaces,
      }) => openModal(
        tester,
        (context, actions) => showReservationCreateModal(
          context,
          reservation,
          availableStores: [fakeStoreSummary, otherStore],
          initialSpaceOptions: spaces ?? fakeStore.spaceOptions,
          onSaved: actions.createReservation,
        ),
      ),
    ),
    (
      '예약 수정',
      '완료',
      (
        WidgetTester tester,
        Reservation reservation, {
        List<SpaceOption>? spaces,
      }) async {
        await openModal(
          tester,
          (context, actions) => showReservationDetailModal(
            context,
            reservation,
            availableStores: [fakeStoreSummary, otherStore],
            initialSpaceOptions: spaces ?? fakeStore.spaceOptions,
            onSaved:
                (
                  updated, {
                  required original,
                  required applyCurrentPrice,
                  required allowOverlap,
                }) => actions.updateReservation(
                  updated,
                  original: original,
                  allowOverlap: allowOverlap,
                ),
            onDeleted: actions.deleteReservation,
          ),
        );
        await tester.tap(find.text('편집'));
        await tester.pumpAndSettle();
      },
    ),
  ]) {
    Reservation between(DateTime start, DateTime end) =>
        fakeReservation.copyWith(startTime: start, endTime: end);

    /// [label] 휠을 펼치고 [wheel]번째 열(날짜·시·분)을 [items]칸 돌린다
    Future<void> turnWheel(
      WidgetTester tester,
      String label, {
      required int wheel,
      required int items,
    }) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      await tester.drag(
        find
            .descendant(
              of: find.byType(CupertinoDatePicker),
              matching: find.byType(CupertinoPicker),
            )
            .at(wheel),
        Offset(0, -32.0 * items),
        touchSlopY: 0,
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
    }

    group('$name 창의 날짜는 달력이 다루는 범위까지만 고를 수 있다', () {
      testWidgets('퇴실은 마지막 날의 자정까지 고를 수 있다', (tester) async {
        await open(
          tester,
          between(DateTime(2050, 12, 31, 22), DateTime(2050, 12, 31, 23)),
        );
        await turnWheel(tester, '퇴실 일시', wheel: 0, items: 1);

        expect(find.text('2050. 12. 31. (토) 22:00'), findsOneWidget);
        expect(find.text('2051. 01. 01. (일) 00:00'), findsOneWidget);
      });

      testWidgets('입실을 늦춰 퇴실이 함께 밀려도 마지막 날의 자정을 넘지 않는다', (tester) async {
        await open(
          tester,
          between(DateTime(2050, 12, 31, 22, 30), DateTime(2050, 12, 31, 23)),
        );
        await turnWheel(tester, '입실 일시', wheel: 1, items: 1);

        expect(find.text('2050. 12. 31. (토) 23:30'), findsOneWidget);
        expect(find.text('2051. 01. 01. (일) 00:00'), findsOneWidget);
      });

      testWidgets('입실은 마지막 날을 넘지 않는다', (tester) async {
        await open(
          tester,
          between(DateTime(2050, 12, 31, 22), DateTime(2050, 12, 31, 23)),
        );
        await turnWheel(tester, '입실 일시', wheel: 0, items: 1);

        expect(find.textContaining('2050. 12. 31. (토)'), findsWidgets);
        expect(find.textContaining('2051. 01. 01. (일) 2'), findsNothing);
      });

      testWidgets('퇴실을 앞당겨 입실이 함께 밀려도 첫날보다 이르지 않다', (tester) async {
        await open(
          tester,
          between(DateTime(2004, 1, 1, 0, 30), DateTime(2004, 1, 1, 1, 10)),
        );
        await turnWheel(tester, '퇴실 일시', wheel: 1, items: -1);

        expect(find.text('2004. 01. 01. (목) 00:00'), findsOneWidget);
        expect(find.text('2004. 01. 01. (목) 00:10'), findsOneWidget);
      });

      testWidgets('하루종일 예약의 퇴실 일은 마지막 날까지다', (tester) async {
        await open(
          tester,
          between(
            DateTime(2050, 12, 30),
            DateTime(2050, 12, 31),
          ).copyWith(isAllDay: true),
        );
        // 연도 열을 한 칸 돌리면 2051년이 된다
        await turnWheel(tester, '퇴실 일', wheel: 2, items: 1);

        expect(find.textContaining('2051.'), findsNothing);
        expect(find.text('2050. 12. 31. (토)'), findsOneWidget);
      });

      testWidgets('자동 입력이 범위 밖의 날짜를 읽으면 넣지 않고 확인하라고 알린다', (tester) async {
        await open(tester, fakeReservation);
        await readScreenshot(
          tester,
          startTime: DateTime(2062, 5, 1, 10),
          endTime: DateTime(2062, 5, 1, 12),
        );

        expect(find.text(ocrAlertTitle), findsOneWidget);
        expect(find.textContaining('시작 시간, 종료 시간'), findsOneWidget);
        expect(find.text('2026. 05. 01. (금) 10:00'), findsOneWidget);
        expect(find.text('2026. 05. 01. (금) 12:00'), findsOneWidget);
      });

      for (final (reason, endTime) in [
        ('읽지 못하면', null),
        ('범위 밖으로 읽으면', DateTime(2062, 5, 1, 12)),
        // 자정을 넘긴 퇴실을 입실과 같은 날짜로 읽은 경우다
        ('입실보다 이르게 읽으면', DateTime(2026, 4, 24, 2)),
        ('입실과 같게 읽으면', DateTime(2026, 4, 24, 15)),
      ]) {
        testWidgets('자동 입력이 입실만 넣고 퇴실을 $reason 퇴실을 새 입실에 맞추고 확인하라고 알린다', (
          tester,
        ) async {
          await open(tester, fakeReservation);
          await readScreenshot(
            tester,
            startTime: DateTime(2026, 4, 24, 15),
            endTime: endTime,
          );

          expect(find.textContaining('종료 시간'), findsOneWidget);
          expect(find.text('2026. 04. 24. (금) 15:00'), findsOneWidget);
          expect(find.text('2026. 04. 24. (금) 16:00'), findsOneWidget);
        });
      }

      // 열린 휠은 이전 값에 머물러 있어, 돌리면 읽은 값을 이전 값 기준으로 덮어쓴다
      for (final label in ['입실 일시', '퇴실 일시']) {
        testWidgets('자동 입력하면 열려 있던 $label 휠을 닫는다', (tester) async {
          await open(tester, fakeReservation);
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          expect(find.byType(CupertinoDatePicker), findsOneWidget);

          await readScreenshot(
            tester,
            startTime: DateTime(2026, 4, 24, 15),
            endTime: DateTime(2026, 4, 24, 18),
          );

          expect(find.byType(CupertinoDatePicker), findsNothing);
        });
      }
    });

    // 미국 동부의 서머타임 전환일로 하루가 23·25시간이다.
    // `TZ=America/New_York fvm flutter test <이 파일>`로 확인한다
    testWidgets('$name 창은 하루종일 예약이 서머타임 전환일에 끝나도 마지막으로 쓰는 날을 보여준다', (
      tester,
    ) async {
      await open(
        tester,
        between(
          DateTime(2027, 3, 12),
          DateTime(2027, 3, 15),
        ).copyWith(isAllDay: true),
      );

      expect(find.text('2027. 03. 12. (금)'), findsOneWidget);
      expect(find.text('2027. 03. 14. (일)'), findsOneWidget);
    });

    testWidgets('$name 창에서 하루종일 예약의 퇴실 일을 서머타임 전환일로 바꾸면 다음 날 자정까지로 저장한다', (
      tester,
    ) async {
      await open(
        tester,
        between(
          DateTime(2027, 11, 5),
          DateTime(2027, 11, 7),
        ).copyWith(isAllDay: true),
      );
      await turnWheel(tester, '퇴실 일', wheel: 1, items: 1);
      expect(find.text('2027. 11. 07. (일)'), findsOneWidget);

      result.complete(true);
      await tester.tap(find.text(saveLabel));
      await tester.pumpAndSettle();

      expect(sentReservation?.startTime, DateTime(2027, 11, 5));
      expect(sentReservation?.endTime, DateTime(2027, 11, 8));
    });

    testWidgets('$name 창에 자동 입력한 메모는 입력할 수 있는 글자 수까지만 들어간다', (tester) async {
      await open(tester, fakeReservation);
      // 이모지 하나는 UTF-16으로 두 단위지만 한 글자로 센다
      await readScreenshot(tester, memo: '😀' * (maxMemoCharCount + 1));

      final memo = tester.widget<MemoTextField>(find.byType(MemoTextField));
      expect(memo.controller.text, '😀' * maxMemoCharCount);
    });

    for (final headCount in [null, 0]) {
      testWidgets('$name 창의 자동 입력이 인원을 $headCount(으)로 읽으면 확인하라고 알린다', (
        tester,
      ) async {
        await open(tester, fakeReservation);
        await readScreenshot(
          tester,
          customerName: null,
          customerPhone: null,
          headCount: headCount,
          startTime: DateTime(2026, 5, 24, 9),
          endTime: DateTime(2026, 5, 24, 22),
        );

        expect(find.text('다음 항목을 직접 확인해 주세요:\n예약자명, 인원, 연락처'), findsOneWidget);
      });
    }

    for (final (way, changeStore)
        in <(String, Future<void> Function(WidgetTester))>[
          (
            '직접 바꾸면',
            (tester) async {
              await tester.tap(find.text(fakeStoreSummary.name));
              await tester.pumpAndSettle();
              await tester.tap(find.text(otherStore.name));
              await tester.pumpAndSettle();
              // 수정 창은 점포를 바꿀지 묻는다
              if (name == '예약 수정') await tapInDialog(tester, '변경');
            },
          ),
          (
            '자동 입력으로 바꾸면',
            (tester) => readScreenshot(
              tester,
              storeName: otherStore.name,
              startTime: fakeReservation.startTime,
              endTime: fakeReservation.endTime,
            ),
          ),
        ]) {
      testWidgets(
        '$name 창에서 점포를 $way 새 점포의 공간 목록을 받을 때까지 이전 점포의 요금을 보여주지 않는다',
        (tester) async {
          await open(tester, fakeReservation, spaces: [hourlySpace(10000)]);
          expect(find.text('20,000원'), findsOneWidget);

          await changeStore(tester);
          expect(find.text('20,000원'), findsNothing);
          spaceRequests[otherStore.id]!.single.complete(null);
          await tester.pumpAndSettle();
          expect(find.text('20,000원'), findsNothing);
          if (name == '예약 등록') await tapInDialog(tester, '확인');

          await tester.tap(find.text('다시 불러오기'));
          await tester.pump();
          spaceRequests[otherStore.id]!.last.complete([hourlySpace(30000)]);
          await tester.pumpAndSettle();
          expect(find.text('60,000원'), findsOneWidget);
        },
      );
    }

    for (final (typed, shown, saved) in [
      ('-3000', '-3,000원', -3000),
      ('12000', '12,000원', 12000),
    ]) {
      testWidgets("$name 창의 추가 요금/할인에 $typed을 쓰고 나오면 '원'을 붙이고 그 금액으로 저장한다", (
        tester,
      ) async {
        await open(tester, fakeReservation);
        final field = adjustmentField;
        String text() => tester.widget<TextField>(field).controller!.text;
        expect(text(), '-5,000원');
        await tester.tap(field);
        await tester.pumpAndSettle();
        expect(text(), '-5,000');

        await tester.enterText(field, typed);
        await tester.tap(find.text('홍길동'));
        await tester.pumpAndSettle();
        expect(text(), shown);

        result.complete(true);
        await tester.tap(find.text(saveLabel));
        await tester.pumpAndSettle();
        expect(sentReservation?.priceAdjustment, saved);
      });
    }
  }
}
