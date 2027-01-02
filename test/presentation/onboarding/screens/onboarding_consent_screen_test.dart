import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/constants/app_constants.dart';
import 'package:studio_chance/domain/entities/holiday_calendar.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/use_cases/auth_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/holiday_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/user_use_case_provider.dart';
import 'package:studio_chance/presentation/onboarding/widgets/consent_check_row.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/router/app_router.dart';
import 'package:studio_chance/router/router_path.dart';

import '../../../helpers/fake_entities.dart';
import '../../../helpers/mocks.dart';
import '../../../helpers/url_launcher_stub.dart';

Duration? _noRetry(int retryCount, Object error) => null;

void main() {
  const signUpGuide = '약관에 동의해 주세요';
  const allRow = '전체 동의 (선택 항목 포함)';
  const termsRow = '(필수) 이용약관';
  const usageDataRow = '(선택) 사용 데이터 수집';
  const nicknameGuide = '사용하실 닉네임을 입력해 주세요';

  final newUser = fakeUser.copyWith(
    nickname: null,
    storeInfos: [],
    agreedNoticeVersions: {},
  );

  late MockAuthUseCase authUseCase;
  late MockConsentUseCase consentUseCase;
  late MockUserUseCase userUseCase;
  late User currentUser;

  /// 정하면 사용자 정보를 읽을 때 이 오류로 실패한다. 실제처럼 읽을 때마다 새로 만든다
  Exception Function()? userLoadingError;
  Completer<void>? userLoading;

  setUpAll(() => registerFallbackValue(<ConsentType, bool>{}));

  setUp(() {
    authUseCase = MockAuthUseCase();
    when(() => authUseCase.getLinkedProviders())
        .thenReturn([SocialProvider.google]);
    consentUseCase = MockConsentUseCase();
    userUseCase = MockUserUseCase();
    userLoadingError = null;
    userLoading = null;
  });

  Future<Either<Exception, void>> save(Map<ConsentType, bool> agreements) =>
      consentUseCase.saveConsents(uid: newUser.id, agreements: agreements);

  Future<Either<Exception, void>> saveAny() => consentUseCase.saveConsents(
    uid: any(named: 'uid'),
    agreements: any(named: 'agreements'),
  );

  void stubSave(Either<Exception, void> result) =>
      when(saveAny).thenAnswer((_) async => result);

  /// [user]로 로그인된 채 앱을 켠다
  ///
  /// 사용자 정보를 읽지 못했을 때의 자동 재시도는 [retry]로 정한다. 앱에서는 Riverpod 기본값이라 켜져 있다
  Future<void> openApp(
    WidgetTester tester, {
    User? user,
    Duration? Function(int retryCount, Object error)? retry = _noRetry,
  }) async {
    currentUser = user ?? newUser;
    final holidayUseCase = MockHolidayUseCase();
    when(() => holidayUseCase.getHolidayCalendar(years: any(named: 'years')))
        .thenAnswer((_) async => right(const HolidayCalendar()));

    await tester.pumpWidget(
      ProviderScope(
        retry: retry,
        overrides: [
          currentUserProvider.overrideWith((ref) async {
            await userLoading?.future;
            if (userLoadingError case final createError?) throw createError();
            return currentUser;
          }),
          authUseCaseProvider.overrideWith((ref) => authUseCase),
          consentUseCaseProvider.overrideWith((ref) => consentUseCase),
          userUseCaseProvider.overrideWith((ref) => userUseCase),
          holidayUseCaseProvider.overrideWith((ref) => holidayUseCase),
        ],
        child: Consumer(
          builder: (context, ref, _) =>
              MaterialApp.router(routerConfig: ref.watch(goRouterProvider)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  bool isChecked(WidgetTester tester, String label) => tester
      .widget<ConsentCheckRow>(find.widgetWithText(ConsentCheckRow, label))
      .isChecked;

  group('가입', () {
    testWidgets('닉네임을 정하기 전에 동의를 묻고, 처음에는 아무것도 체크하지 않는다', (tester) async {
      await openApp(tester);

      expect(find.text(signUpGuide), findsOneWidget);
      expect(find.text(nicknameGuide), findsNothing);
      for (final row in [allRow, termsRow, usageDataRow]) {
        expect(isChecked(tester, row), isFalse, reason: row);
      }
    });

    // enabled를 정하지 않으면 iOS의 VoiceOver가 누를 수 없는 항목으로 읽는다
    testWidgets('동의 항목을 스크린 리더가 누를 수 있는 체크 항목으로 읽는다', (tester) async {
      await openApp(tester);

      for (final row in [allRow, termsRow, usageDataRow]) {
        expect(
          tester.getSemantics(find.text(row)),
          isSemantics(
            hasCheckedState: true,
            isChecked: false,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
          reason: row,
        );
      }
    });

    testWidgets('이용약관에 동의하지 않으면 다음으로 넘어갈 수 없다', (tester) async {
      await openApp(tester);

      await tapText(tester, usageDataRow);
      await tapText(tester, '다음');

      expect(find.text(signUpGuide), findsOneWidget);
      verifyNever(saveAny);
    });

    testWidgets('선택 항목에 동의하지 않아도 저장하고 닉네임 설정으로 넘어간다', (tester) async {
      stubSave(right(null));
      await openApp(tester);

      await tapText(tester, termsRow);
      await tapText(tester, '다음');

      verify(
        () => save({ConsentType.terms: true, ConsentType.usageData: false}),
      ).called(1);
      expect(find.text(nicknameGuide), findsOneWidget);
    });

    testWidgets('전체 동의는 모든 항목을 함께 바꾸고, 하나라도 풀면 풀린다', (tester) async {
      stubSave(right(null));
      await openApp(tester);

      await tapText(tester, allRow);
      expect(isChecked(tester, termsRow), isTrue);
      expect(isChecked(tester, usageDataRow), isTrue);
      await tapText(tester, usageDataRow);
      expect(isChecked(tester, allRow), isFalse);
      expect(isChecked(tester, termsRow), isTrue);
      await tapText(tester, allRow);
      await tapText(tester, '다음');

      verify(() => save({ConsentType.terms: true, ConsentType.usageData: true}))
          .called(1);
    });

    testWidgets('동의를 저장하지 못하면 알리고 이 화면에 머문다', (tester) async {
      final error = UserNetworkException(message: '오프라인');
      stubSave(left(error));
      await openApp(tester);

      await tapText(tester, termsRow);
      await tapText(tester, '다음');
      expect(find.text(error.title), findsOneWidget);
      await tapText(tester, '확인');

      expect(find.text(signUpGuide), findsOneWidget);
      expect(find.text(nicknameGuide), findsNothing);
    });

    // 서버에는 저장되고 응답만 끊겼을 수 있다. 그대로 넘어가면 풀어 둔 동의가 계정에 남는다
    testWidgets('바꾼 동의를 저장하지 못하면 마지막으로 저장한 값으로 되돌려도 다시 저장한다', (tester) async {
      stubSave(right(null));
      await openApp(tester);
      await tapText(tester, termsRow);
      await tapText(tester, '다음');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      stubSave(left(UserNetworkException(message: '응답 끊김')));
      await tapText(tester, usageDataRow);
      await tapText(tester, '다음');
      await tapText(tester, '확인');

      stubSave(right(null));
      await tapText(tester, usageDataRow);
      await tapText(tester, '다음');

      verifyInOrder([
        () => save({ConsentType.terms: true, ConsentType.usageData: false}),
        () => save({ConsentType.terms: true, ConsentType.usageData: true}),
        () => save({ConsentType.terms: true, ConsentType.usageData: false}),
      ]);
      expect(find.text(nicknameGuide), findsOneWidget);
    });

    // 저장하는 동안 로그아웃하면 로그인하지 않은 채 수집이 켜지고, 체크를 풀면 표시와 저장한 값이 달라진다
    testWidgets('동의를 저장하는 동안에는 로그아웃하거나 체크를 바꿀 수 없다', (tester) async {
      final saving = Completer<Either<Exception, void>>();
      when(saveAny).thenAnswer((_) => saving.future);
      await openApp(tester);
      await tapText(tester, allRow);
      await tester.tap(find.text('다음'));
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.tap(find.byType(BackButton), warnIfMissed: false);
      await tester.tap(find.text(usageDataRow), warnIfMissed: false);
      await tester.pump();
      expect(find.text('로그인 화면으로 돌아갈까요?'), findsNothing);
      saving.complete(right(null));
      await tester.pumpAndSettle();

      // 체크가 풀리지 않았으면 돌아와 다시 넘어가도 바뀐 것이 없다
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tapText(tester, '다음');
      expect(find.text(nicknameGuide), findsOneWidget);
      verify(saveAny).called(1);
    });

    testWidgets('닉네임 설정에서 돌아와 동의를 풀면 철회를 저장한다', (tester) async {
      stubSave(right(null));
      await openApp(tester);
      await tapText(tester, allRow);
      await tapText(tester, '다음');

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(signUpGuide), findsOneWidget);
      await tapText(tester, usageDataRow);
      await tapText(tester, '다음');

      verifyInOrder([
        () => save({ConsentType.terms: true, ConsentType.usageData: true}),
        () => save({ConsentType.terms: true, ConsentType.usageData: false}),
      ]);
      expect(find.text(nicknameGuide), findsOneWidget);
    });

    testWidgets('가입을 중단했다 다시 들어오면 이 화면부터 시작하고 전에 한 동의가 남아 있다', (tester) async {
      await openApp(
        tester,
        user: newUser.copyWith(
          agreedNoticeVersions: {
            ConsentType.terms: ConsentType.terms.noticeVersion,
          },
        ),
      );

      expect(isChecked(tester, termsRow), isTrue);
      expect(isChecked(tester, usageDataRow), isFalse);
    });

    // 이전 안내문에 한 동의가 남으면 가입을 마치자마자 다시 묻는다
    testWidgets('가입을 중단한 사이 안내문이 바뀌면 이전 동의를 지운다', (tester) async {
      stubSave(right(null));
      await openApp(
        tester,
        user: newUser.copyWith(
          agreedNoticeVersions: {
            ConsentType.terms: ConsentType.terms.noticeVersion,
            ConsentType.usageData: ConsentType.usageData.noticeVersion - 1,
          },
        ),
      );
      expect(isChecked(tester, usageDataRow), isFalse);

      await tapText(tester, '다음');

      verify(
        () => save({ConsentType.terms: true, ConsentType.usageData: false}),
      ).called(1);
    });

    testWidgets('뒤로 가면 확인을 받고 로그아웃한다', (tester) async {
      when(() => authUseCase.signOut()).thenAnswer((_) async {});
      await openApp(tester);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      verifyNever(() => authUseCase.signOut());
      expect(find.text('로그인 화면으로 돌아갈까요?'), findsOneWidget);
      await tapText(tester, '확인');

      verify(() => authUseCase.signOut()).called(1);
    });

    testWidgets('로그아웃하는 동안 로딩을 보여주고, 다음으로 넘어가거나 다시 로그아웃할 수 없다', (tester) async {
      final signingOut = Completer<void>();
      when(() => authUseCase.signOut()).thenAnswer((_) => signingOut.future);
      await openApp(tester);
      await tapText(tester, termsRow);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('확인'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.tap(find.text('다음'), warnIfMissed: false);
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(signUpGuide), findsOneWidget);
      expect(find.text('로그인 화면으로 돌아갈까요?'), findsNothing);
      verifyNever(saveAny);
      signingOut.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('닉네임을 저장하는 동안 뒤로 가도 오류 없이 저장을 마치고 이 화면에 머문다', (tester) async {
      final saving = Completer<Either<Exception, void>>();
      stubSave(right(null));
      when(() => userUseCase.getCurrentUser())
          .thenAnswer((_) async => right(newUser));
      when(() => userUseCase.updateUser(uid: newUser.id, nickname: '새닉네임'))
          .thenAnswer((_) => saving.future);
      await openApp(tester);
      await tapText(tester, termsRow);
      await tapText(tester, '다음');
      await tester.enterText(find.byType(TextField), '새닉네임');
      await tester.pump();
      await tester.tap(find.text('다음').last);
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(signUpGuide), findsOneWidget);
      saving.complete(right(null));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text(signUpGuide), findsOneWidget);
      verify(() => userUseCase.updateUser(uid: newUser.id, nickname: '새닉네임'))
          .called(1);
    });

    testWidgets('이용약관과 개인정보 처리방침을 앱 안에서 열어 볼 수 있다', (tester) async {
      final opened = stubUrlLauncher(tester);
      await openApp(tester);

      await tester.tap(find.bySemanticsLabel('이용약관 보기'));
      await tester.pumpAndSettle();
      await tapText(tester, '개인정보 처리방침');

      expect(opened, [termsUrl, privacyPolicyUrl]);
      expect(isChecked(tester, termsRow), isFalse);
    });

    testWidgets('사용 데이터 수집의 자세한 안내를 보고 돌아와도 체크가 남는다', (tester) async {
      await openApp(tester);
      await tapText(tester, termsRow);

      await tester.tap(find.bySemanticsLabel('사용 데이터 수집 안내 보기'));
      await tester.pumpAndSettle();
      expect(find.text('수집하는 항목'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(isChecked(tester, termsRow), isTrue);
      expect(isChecked(tester, usageDataRow), isFalse);
    });
  });

  group('다시 동의받기', () {
    final termsVersion = ConsentType.terms.noticeVersion;
    final usageDataVersion = ConsentType.usageData.noticeVersion;

    final agreedUser = fakeUser.copyWith(
      storeInfos: [],
      agreedNoticeVersions: {ConsentType.terms: termsVersion},
    );
    final termsChanged = agreedUser.copyWith(
      agreedNoticeVersions: {ConsentType.terms: termsVersion - 1},
    );
    final usageDataChanged = agreedUser.copyWith(
      agreedNoticeVersions: {
        ConsentType.terms: termsVersion,
        ConsentType.usageData: usageDataVersion - 1,
      },
    );

    /// 저장하면 다음에 읽는 사용자가 [agreedUser]가 된다
    void stubSaveAndAgree() => when(saveAny).thenAnswer((_) async {
      currentUser = agreedUser;
      return right(null);
    });

    String location(WidgetTester tester) =>
        ProviderScope.containerOf(tester.element(find.byType(Navigator).first))
            .read(goRouterProvider)
            .state
            .uri
            .path;

    testWidgets('이용약관이 바뀌면 이용약관만 묻고, 동의하면 홈을 연다', (tester) async {
      stubSaveAndAgree();
      await openApp(tester, user: termsChanged);
      expect(find.text('이용약관이 바뀌었습니다'), findsOneWidget);
      expect(find.text(allRow), findsNothing);
      expect(find.text(usageDataRow), findsNothing);
      expect(find.byType(BackButton), findsNothing);

      await tapText(tester, '완료');
      verifyNever(saveAny);
      await tapText(tester, termsRow);
      await tapText(tester, '완료');

      verify(() => save({ConsentType.terms: true})).called(1);
      expect(location(tester), SCRoute.home.fullPath);
    });

    testWidgets('약관이 생기기 전에 가입한 사람에게는 바뀌었다고 하지 않는다', (tester) async {
      await openApp(
        tester,
        user: agreedUser.copyWith(agreedNoticeVersions: {}),
      );

      expect(find.text(signUpGuide), findsOneWidget);
      expect(find.text(termsRow), findsOneWidget);
      expect(find.text(usageDataRow), findsNothing);
    });

    testWidgets('사용 데이터 안내가 바뀌면 거절하고도 계속 쓸 수 있다', (tester) async {
      stubSaveAndAgree();
      await openApp(tester, user: usageDataChanged);
      expect(find.text('사용 데이터 안내가 바뀌었습니다'), findsOneWidget);
      expect(find.text(termsRow), findsNothing);
      expect(find.text('계정 화면으로 이동'), findsNothing);

      await tapText(tester, '완료');

      verify(() => save({ConsentType.usageData: false})).called(1);
      expect(location(tester), SCRoute.home.fullPath);
    });

    testWidgets('이용약관에 동의하지 않으면 마이페이지에서 계정을 정리할 수 있고 홈은 열리지 않는다', (
      tester,
    ) async {
      await openApp(tester, user: termsChanged);

      await tapText(tester, '계정 화면으로 이동');
      expect(find.text('로그아웃'), findsOneWidget);
      expect(find.text('계정 삭제'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(location(tester), SCRoute.myPage.fullPath);
      await tapText(tester, '홈');

      expect(find.text('이용약관이 바뀌었습니다'), findsOneWidget);
      expect(location(tester), SCRoute.onboardingConsent.fullPath);
    });

    testWidgets('사용자 정보를 다시 읽는 동안에도, 읽지 못해도 홈은 열리지 않는다', (tester) async {
      await openApp(tester, user: termsChanged);
      await tapText(tester, '계정 화면으로 이동');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      final loading = userLoading = Completer();
      // 마이페이지에서 닉네임 등을 저장하면 사용자 정보를 다시 읽는다
      ProviderScope.containerOf(tester.element(find.byType(Navigator).first))
          .invalidate(currentUserProvider);
      await tester.pump();

      await tester.tap(find.text('홈'));
      await tester.pump(const Duration(seconds: 1));
      expect(location(tester), SCRoute.onboardingConsent.fullPath);

      loading.completeError(UserNetworkException(message: '오프라인'));
      await tester.pumpAndSettle();
      await tapText(tester, '확인');
      await tapText(tester, '계정 화면으로 이동');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tapText(tester, '홈');
      expect(location(tester), SCRoute.onboardingConsent.fullPath);
    });

    testWidgets('저장한 뒤 사용자 정보를 읽지 못하면 알리고 다시 시도할 수 있다', (tester) async {
      final error = UserNetworkException(message: '오프라인');
      when(saveAny).thenAnswer((_) async {
        userLoadingError = () => error;
        return right(null);
      });
      await openApp(tester, user: termsChanged);
      await tapText(tester, termsRow);
      await tapText(tester, '완료');
      expect(find.text(error.title), findsOneWidget);
      await tapText(tester, '확인');

      userLoadingError = null;
      stubSaveAndAgree();
      await tapText(tester, '완료');

      expect(location(tester), SCRoute.home.fullPath);
    });

    group('사용자 정보를 읽지 못해 자동으로 재시도하는 동안', () {
      late UserNetworkException error;

      Future<void> agreeAndFail(WidgetTester tester) async {
        error = UserNetworkException(message: '오프라인');
        when(saveAny).thenAnswer((_) async {
          userLoadingError = () => UserNetworkException(message: '오프라인');
          return right(null);
        });
        await openApp(tester, user: termsChanged, retry: null);
        await tapText(tester, termsRow);
        await tester.tap(find.text('완료'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
      }

      testWidgets('바로 한 번만 알리고, 계정 화면으로 갈 수 있다', (tester) async {
        await agreeAndFail(tester);
        expect(find.text(error.title), findsOneWidget);
        await tapText(tester, '확인');

        await tester.pump(const Duration(seconds: 5));
        await tester.pump(const Duration(seconds: 5));
        expect(find.text(error.title), findsNothing);

        await tapText(tester, '계정 화면으로 이동');
        expect(find.text('계정 삭제'), findsOneWidget);
      });

      testWidgets('다시 시도해서 또 읽지 못하면 다시 알린다', (tester) async {
        await agreeAndFail(tester);
        await tapText(tester, '확인');

        await tester.tap(find.text('완료'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text(error.title), findsOneWidget);
      });

      testWidgets('읽으면 홈을 연다', (tester) async {
        await agreeAndFail(tester);
        await tapText(tester, '확인');

        userLoadingError = null;
        currentUser = agreedUser;
        await tester.pump(const Duration(seconds: 7));
        await tester.pumpAndSettle();

        expect(location(tester), SCRoute.home.fullPath);
      });
    });
  });
}
