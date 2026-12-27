import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/domain/entities/holiday_calendar.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/holiday_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/reservation_use_case_provider.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_create_modal.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_detail_modal.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/reservation_ocr_controller.dart';

import '../../../helpers/fake_entities.dart';
import '../../../helpers/mocks.dart';

/// 사진 선택 화면을 여는 대신 횟수만 센다. 사용자는 사진을 고르지 않고 닫는다
class _FakeOcrController extends ReservationOcrController {
  static int pickCount = 0;

  @override
  Future<Uint8List?> pickForPreview() async {
    pickCount++;
    return null;
  }
}

/// 스크린샷은 동의한 계정에서만 보낼 수 있으므로, 사진을 고르기 전에 동의부터 받는다 (ADR-0010).
/// 예약 추가와 수정이 같은 동의를 거치는지 두 모달에서 모두 확인한다.
void main() {
  const ocrButton = '스크린샷으로 자동 입력';
  const consentTitle = '스크린샷을 Google로 보낼까요?';

  final user = fakeUserWithStores([fakeReservation.storeSummary.id]);
  final agreedUser = user.copyWith(
    agreedNoticeVersions: {
      ConsentType.screenshot: ConsentType.screenshot.noticeVersion,
    },
  );

  late User currentUser;

  /// 있으면 이것이 끝날 때까지 사용자 정보를 다 읽지 못한다
  Completer<void>? userLoading;
  late MockConsentUseCase consentUseCase;

  setUpAll(() => registerFallbackValue(ConsentType.screenshot));

  setUp(() {
    _FakeOcrController.pickCount = 0;
    consentUseCase = MockConsentUseCase();
    userLoading = null;
  });

  void stubSave(Either<Exception, void> result) =>
      when(
        () => consentUseCase.saveConsent(
          uid: user.id,
          type: ConsentType.screenshot,
          isAgreed: true,
        ),
      ).thenAnswer((_) async {
        result.fold((_) {}, (_) => currentUser = agreedUser);
        return result;
      });

  Future<void> openModal(
    WidgetTester tester,
    void Function(BuildContext context) open, {
    required User as,
  }) async {
    currentUser = as;
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final holidayUseCase = MockHolidayUseCase();
    when(() => holidayUseCase.getHolidayCalendar(years: any(named: 'years')))
        .thenAnswer((_) async => right(const HolidayCalendar()));
    final reservationUseCase = MockReservationUseCase();
    when(
      () => reservationUseCase.getReservationCountByCustomer(
        storeId: any(named: 'storeId'),
        customerName: any(named: 'customerName'),
        customerPhone: any(named: 'customerPhone'),
      ),
    ).thenAnswer((_) async => right(1));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((ref) async {
            await userLoading?.future;
            return currentUser;
          }),
          holidayUseCaseProvider.overrideWithValue(holidayUseCase),
          reservationUseCaseProvider.overrideWithValue(reservationUseCase),
          consentUseCaseProvider.overrideWithValue(consentUseCase),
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
                    return TextButton(
                      onPressed: () => open(context),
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

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  final modals =
      <String, Future<void> Function(WidgetTester, {required User as})>{
        '예약 추가': (tester, {required as}) => openModal(
          tester,
          (context) => showReservationCreateModal(
            context,
            fakeReservation,
            initialSpaceOptions: fakeStore.spaceOptions,
            onSaved: (_) async => true,
          ),
          as: as,
        ),
        '예약 수정': (tester, {required as}) async {
          await openModal(
            tester,
            (context) => showReservationDetailModal(
              context,
              fakeReservation,
              initialSpaceOptions: fakeStore.spaceOptions,
              onSaved: (
                _, {
                required fromStoreId,
                required applyCurrentPrice,
              }) async => true,
              onDeleted: (_) async => true,
            ),
            as: as,
          );
          await tapText(tester, '편집');
        },
      };

  for (final MapEntry(key: name, value: open) in modals.entries) {
    group(name, () {
      testWidgets('동의한 적이 있으면 묻지 않고 사진 선택을 연다', (tester) async {
        await open(tester, as: agreedUser);

        await tapText(tester, ocrButton);

        expect(find.text(consentTitle), findsNothing);
        expect(_FakeOcrController.pickCount, 1);
      });

      testWidgets('동의하면 저장한 뒤 사진 선택을 열고 다음부터는 묻지 않는다', (tester) async {
        stubSave(right(null));
        await open(tester, as: user);

        await tapText(tester, ocrButton);
        expect(find.text(consentTitle), findsOneWidget);
        expect(_FakeOcrController.pickCount, 0);
        await tapText(tester, '동의하고 계속');
        expect(_FakeOcrController.pickCount, 1);

        await tapText(tester, ocrButton);
        expect(find.text(consentTitle), findsNothing);
        expect(_FakeOcrController.pickCount, 2);
      });

      testWidgets('동의하지 않으면 사진 선택을 열지 않고 직접 입력을 이어 간다', (tester) async {
        await open(tester, as: user);
        await tester.enterText(find.text('홍길동'), '김철수');
        await tester.pumpAndSettle();

        await tapText(tester, ocrButton);
        await tapText(tester, '동의 안 함');

        expect(_FakeOcrController.pickCount, 0);
        expect(find.text('김철수'), findsOneWidget);
        verifyZeroInteractions(consentUseCase);

        // 거절은 저장하지 않으므로 다시 누르면 또 묻는다
        await tapText(tester, ocrButton);
        expect(find.text(consentTitle), findsOneWidget);
      });

      testWidgets('뒤로 가기로 닫으면 동의하지 않은 것으로 본다', (tester) async {
        await open(tester, as: user);

        await tapText(tester, ocrButton);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text(consentTitle), findsNothing);
        expect(find.text(ocrButton), findsOneWidget);
        expect(_FakeOcrController.pickCount, 0);
        verifyZeroInteractions(consentUseCase);
      });

      testWidgets('철회한 뒤 사용자 정보를 다시 읽는 동안 이전 동의로 열지 않는다', (tester) async {
        await open(tester, as: agreedUser);
        final reload = Completer<void>();
        currentUser = user;
        userLoading = reload;
        ProviderScope.containerOf(tester.element(find.text(ocrButton)))
            .invalidate(currentUserProvider);
        await tester.pump();

        await tester.tap(find.text(ocrButton));
        await tester.pump();
        expect(_FakeOcrController.pickCount, 0);
        reload.complete();
        await tester.pumpAndSettle();

        expect(find.text(consentTitle), findsOneWidget);
        expect(_FakeOcrController.pickCount, 0);
      });

      // 다시 물으면 거절해도 저장된 동의가 남아, 다음에 묻지 않고 보낸다
      testWidgets('동의했는지 읽지 못하면 다시 묻지 않고 알린다', (tester) async {
        await open(tester, as: agreedUser);
        userLoading = Completer<void>();
        ProviderScope.containerOf(tester.element(find.text(ocrButton)))
            .invalidate(currentUserProvider);
        await tester.pump();

        await tester.tap(find.text(ocrButton));
        await tester.pump(const Duration(seconds: 10));
        await tester.pumpAndSettle();

        expect(find.text(consentTitle), findsNothing);
        expect(
          find.text(UserNetworkException(message: '').title),
          findsOneWidget,
        );
        expect(_FakeOcrController.pickCount, 0);
      });

      testWidgets('동의를 저장하지 못하면 알리고 사진 선택을 열지 않는다', (tester) async {
        final error = UserNetworkException(message: '오프라인');
        stubSave(left(error));
        await open(tester, as: user);

        await tapText(tester, ocrButton);
        await tapText(tester, '동의하고 계속');

        expect(find.text(error.title), findsOneWidget);
        expect(_FakeOcrController.pickCount, 0);
      });
    });
  }
}
