import 'dart:async';
import 'dart:convert';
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
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/holiday_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/reservation_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_create_modal.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_detail_modal.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/reservation_ocr_controller.dart';

import '../../../helpers/fake_entities.dart';
import '../../../helpers/mocks.dart';

/// 사진 선택 화면을 여는 대신 횟수만 센다. [picked]가 없으면 사진을 고르지 않고 닫은 것이다
class _FakeOcrController extends ReservationOcrController {
  static int pickCount = 0;
  static int analyzeCount = 0;
  static Uint8List? picked;

  /// 있으면 이것이 끝날 때까지 분석한다
  static Completer<void>? analyzing;

  @override
  Future<Uint8List?> pickForPreview() async {
    pickCount++;
    return picked;
  }

  @override
  Future<void> analyzeImage(
    Uint8List bytes, {
    Map<String, List<String>>? storeSpaceMap,
  }) async {
    analyzeCount++;
    final analyzing = _FakeOcrController.analyzing;
    if (analyzing == null) return;
    state = const AsyncLoading();
    await analyzing.future;
    state = const AsyncData(null);
  }
}

/// 1×1 투명 PNG
final _transparentPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

/// 스크린샷은 동의한 계정에서만 보낼 수 있으므로, 사진을 고르기 전에 동의부터 받는다 (ADR-0010).
/// 예약 추가와 수정이 같은 동의를 거치는지 두 모달에서 모두 확인한다. 두 모달이 함께 쓰는
/// `ensureScreenshotConsent`의 동작은 한 모달에서만 확인한다.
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

  /// 예약 창이 저장·삭제를 요청한 횟수
  late int actionCount;

  /// 있으면 이것이 끝날 때까지 사용자 정보를 다 읽지 못한다
  Completer<void>? userLoading;
  late MockConsentUseCase consentUseCase;
  late MockStoreUseCase storeUseCase;

  setUpAll(() => registerFallbackValue(<ConsentType, bool>{}));

  setUp(() {
    _FakeOcrController.pickCount = 0;
    _FakeOcrController.analyzeCount = 0;
    _FakeOcrController.picked = null;
    _FakeOcrController.analyzing = null;
    storeUseCase = MockStoreUseCase();
    consentUseCase = MockConsentUseCase();
    userLoading = null;
    actionCount = 0;
  });

  void stubSave(Either<Exception, void> result) =>
      when(
        () => consentUseCase.saveConsents(
          uid: user.id,
          agreements: {ConsentType.screenshot: true},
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
            onSaved: (_, {required allowOverlap}) async {
              actionCount++;
              return true;
            },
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
              onSaved:
                  (
                    updated, {
                    required original,
                    required applyCurrentPrice,
                    required allowOverlap,
                  }) async {
                    actionCount++;
                    return updated;
                  },
              onDeleted: (_) async => true,
            ),
            as: as,
          );
          await tapText(tester, '편집');
        },
      };

  testWidgets('스크린샷을 분석하는 동안에는 예약을 삭제할 수 없다', (tester) async {
    final analyzing = Completer<void>();
    when(() => storeUseCase.getSpaceOptions(any()))
        .thenAnswer((_) async => right(fakeStore.spaceOptions));
    _FakeOcrController.picked = _transparentPng;
    _FakeOcrController.analyzing = analyzing;
    await modals['예약 수정']!(tester, as: agreedUser);
    await tapText(tester, ocrButton);
    await tapText(tester, '확인');
    await tester.ensureVisible(find.text('예약 삭제'));

    await tapText(tester, '예약 삭제');
    expect(find.text('취소'), findsOneWidget);
    analyzing.complete();
    await tester.pumpAndSettle();
    await tapText(tester, '예약 삭제');

    // 편집 화면의 취소에 확인 창의 취소가 더해진다
    expect(find.text('취소'), findsNWidgets(2));
  });

  testWidgets('분석을 준비하는 동안 편집을 취소하면 스크린샷을 보내지 않는다', (tester) async {
    final spaceOptions = Completer<Either<Exception, List<SpaceOption>>>();
    when(() => storeUseCase.getSpaceOptions(any()))
        .thenAnswer((_) => spaceOptions.future);
    _FakeOcrController.picked = _transparentPng;
    await modals['예약 수정']!(tester, as: agreedUser);
    await tapText(tester, ocrButton);
    await tapText(tester, '확인');

    await tapText(tester, '취소');
    spaceOptions.complete(right(fakeStore.spaceOptions));
    await tester.pumpAndSettle();

    expect(find.text('예약 정보'), findsOneWidget);
    expect(_FakeOcrController.analyzeCount, 0);
  });

  group('ensureScreenshotConsent', () {
    final open = modals['예약 추가']!;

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

  for (final MapEntry(key: name, value: open) in modals.entries) {
    group(name, () {
      final saveLabel = name == '예약 추가' ? '저장' : '완료';

      testWidgets('동의를 확인하는 동안 다시 눌러도 동의 창이 하나만 뜬다', (tester) async {
        await open(tester, as: user);
        final reload = Completer<void>();
        userLoading = reload;
        ProviderScope.containerOf(tester.element(find.text(ocrButton)))
            .invalidate(currentUserProvider);
        await tester.pump();

        await tester.tap(find.text(ocrButton));
        await tester.pump();
        await tester.tap(find.text(ocrButton));
        await tester.pump();
        reload.complete();
        await tester.pumpAndSettle();

        expect(find.text(consentTitle), findsOneWidget);
        await tapText(tester, '동의 안 함');
        expect(find.text(consentTitle), findsNothing);
        // 거절한 뒤에는 다시 누를 수 있다
        await tapText(tester, ocrButton);
        expect(find.text(consentTitle), findsOneWidget);
      });

      // 저장하는 도중에 결과가 들어오면 예약 창 위에 알림 창이 떠, 예약 창 대신 그 창이 닫힌다
      testWidgets('스크린샷을 분석하는 동안에는 저장할 수 없고, 끝나면 저장할 수 있다', (tester) async {
        final analyzing = Completer<void>();
        when(() => storeUseCase.getSpaceOptions(any()))
            .thenAnswer((_) async => right(fakeStore.spaceOptions));
        _FakeOcrController.picked = _transparentPng;
        _FakeOcrController.analyzing = analyzing;
        await open(tester, as: agreedUser);
        await tapText(tester, ocrButton);
        await tapText(tester, '확인');
        expect(find.text('분석 중...'), findsOneWidget);

        await tapText(tester, saveLabel);
        expect(actionCount, 0);
        analyzing.complete();
        await tester.pumpAndSettle();
        await tapText(tester, saveLabel);

        expect(actionCount, 1);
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

      testWidgets('사진을 확정하고 분석을 준비하는 동안에는 다시 누를 수 없다', (tester) async {
        final spaceOptions = Completer<Either<Exception, List<SpaceOption>>>();
        when(() => storeUseCase.getSpaceOptions(any()))
            .thenAnswer((_) => spaceOptions.future);
        _FakeOcrController.picked = _transparentPng;
        await open(tester, as: agreedUser);
        await tapText(tester, ocrButton);
        await tapText(tester, '확인');

        await tapText(tester, ocrButton);
        expect(_FakeOcrController.pickCount, 1);
        spaceOptions.complete(right(fakeStore.spaceOptions));
        await tester.pumpAndSettle();

        expect(_FakeOcrController.analyzeCount, 1);
        await tapText(tester, ocrButton);
        expect(_FakeOcrController.pickCount, 2);
      });
    });
  }
}
