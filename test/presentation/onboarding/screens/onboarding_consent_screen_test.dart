import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/use_cases/auth_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/user_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/router/app_router.dart';

import '../../../helpers/fake_entities.dart';
import '../../../helpers/mocks.dart';

void main() {
  const consentGuide = '사용 데이터를 수집해도 될까요?';
  const consentRow = '(선택) 사용 데이터 수집';
  const nicknameGuide = '사용하실 닉네임을 입력해 주세요';

  final newUser = fakeUser.copyWith(nickname: null, storeInfos: []);

  late MockAuthUseCase authUseCase;
  late MockConsentUseCase consentUseCase;
  late MockUserUseCase userUseCase;

  setUpAll(() => registerFallbackValue(ConsentType.usageData));

  setUp(() {
    authUseCase = MockAuthUseCase();
    consentUseCase = MockConsentUseCase();
    userUseCase = MockUserUseCase();
  });

  Future<Either<Exception, void>> saveUsageData({required bool isAgreed}) =>
      consentUseCase.saveConsent(
        uid: newUser.id,
        type: ConsentType.usageData,
        isAgreed: isAgreed,
      );

  void stubSave(Either<Exception, void> result) => when(
    () => consentUseCase.saveConsent(
      uid: any(named: 'uid'),
      type: any(named: 'type'),
      isAgreed: any(named: 'isAgreed'),
    ),
  ).thenAnswer((_) async => result);

  void verifyNothingSaved() => verifyNever(
    () => consentUseCase.saveConsent(
      uid: any(named: 'uid'),
      type: any(named: 'type'),
      isAgreed: any(named: 'isAgreed'),
    ),
  );

  /// 닉네임을 아직 정하지 않은 [user]로 로그인된 채 앱을 켠다
  Future<void> openApp(WidgetTester tester, {User? user}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((ref) async => user ?? newUser),
          authUseCaseProvider.overrideWith((ref) => authUseCase),
          consentUseCaseProvider.overrideWith((ref) => consentUseCase),
          userUseCaseProvider.overrideWith((ref) => userUseCase),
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

  testWidgets('가입하면 닉네임을 정하기 전에 사용 데이터 수집 동의를 묻는다', (tester) async {
    await openApp(tester);

    expect(find.text(consentGuide), findsOneWidget);
    expect(find.text(nicknameGuide), findsNothing);
  });

  testWidgets('동의하지 않아도 저장 없이 닉네임 설정으로 넘어간다', (tester) async {
    await openApp(tester);

    await tapText(tester, '다음');

    expect(find.text(nicknameGuide), findsOneWidget);
    verifyNothingSaved();
  });

  testWidgets('동의하면 저장한 뒤 닉네임 설정으로 넘어간다', (tester) async {
    stubSave(right(null));
    await openApp(tester);

    await tapText(tester, consentRow);
    await tapText(tester, '다음');

    verify(() => saveUsageData(isAgreed: true)).called(1);
    expect(find.text(nicknameGuide), findsOneWidget);
  });

  testWidgets('동의를 저장하지 못하면 알리고 이 화면에 머문다', (tester) async {
    final error = UserNetworkException(message: '오프라인');
    stubSave(left(error));
    await openApp(tester);

    await tapText(tester, consentRow);
    await tapText(tester, '다음');
    expect(find.text(error.title), findsOneWidget);
    await tapText(tester, '확인');

    expect(find.text(consentGuide), findsOneWidget);
    expect(find.text(nicknameGuide), findsNothing);
  });

  // 서버에는 저장되고 응답만 끊겼을 수 있다. 그대로 넘어가면 풀어 둔 동의가 계정에 남는다
  testWidgets('저장하지 못한 뒤 동의를 풀면 철회를 저장하고 넘어간다', (tester) async {
    stubSave(left(UserNetworkException(message: '응답 끊김')));
    await openApp(tester);
    await tapText(tester, consentRow);
    await tapText(tester, '다음');
    await tapText(tester, '확인');

    stubSave(right(null));
    await tapText(tester, consentRow);
    await tapText(tester, '다음');

    verify(() => saveUsageData(isAgreed: false)).called(1);
    expect(find.text(nicknameGuide), findsOneWidget);
  });

  // 저장하는 동안 로그아웃하면 로그인하지 않은 채 수집이 켜지고, 체크를 풀면 표시와 저장한 값이 달라진다
  testWidgets('동의를 저장하는 동안에는 로그아웃하거나 체크를 바꿀 수 없다', (tester) async {
    final saving = Completer<Either<Exception, void>>();
    when(() => saveUsageData(isAgreed: true)).thenAnswer((_) => saving.future);
    await openApp(tester);
    await tapText(tester, consentRow);
    await tester.tap(find.text('다음'));
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.tap(find.byType(BackButton), warnIfMissed: false);
    await tester.tap(find.text(consentRow), warnIfMissed: false);
    await tester.pump();
    expect(find.text('로그인 화면으로 돌아갈까요?'), findsNothing);
    saving.complete(right(null));
    await tester.pumpAndSettle();

    // 체크가 풀리지 않았으면 돌아와 다시 넘어가도 바뀐 것이 없다
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapText(tester, '다음');
    expect(find.text(nicknameGuide), findsOneWidget);
    verify(() => saveUsageData(isAgreed: true)).called(1);
    verifyNever(() => saveUsageData(isAgreed: false));
  });

  testWidgets('닉네임 설정에서 돌아와 동의를 풀면 철회를 저장한다', (tester) async {
    stubSave(right(null));
    await openApp(tester);
    await tapText(tester, consentRow);
    await tapText(tester, '다음');

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text(consentGuide), findsOneWidget);
    await tapText(tester, consentRow);
    await tapText(tester, '다음');

    verifyInOrder([
      () => saveUsageData(isAgreed: true),
      () => saveUsageData(isAgreed: false),
    ]);
    expect(find.text(nicknameGuide), findsOneWidget);
  });

  testWidgets('가입을 중단했다 다시 들어오면 이 화면부터 시작하고 전에 한 동의가 남아 있다', (tester) async {
    stubSave(right(null));
    await openApp(
      tester,
      user: newUser.copyWith(
        agreedNoticeVersions: {
          ConsentType.usageData: ConsentType.usageData.noticeVersion,
        },
      ),
    );
    expect(find.text(consentGuide), findsOneWidget);

    await tapText(tester, consentRow);
    await tapText(tester, '다음');

    verify(() => saveUsageData(isAgreed: false)).called(1);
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
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('확인'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.tap(find.text('다음'), warnIfMissed: false);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text(consentGuide), findsOneWidget);
    expect(find.text('로그인 화면으로 돌아갈까요?'), findsNothing);
    signingOut.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('닉네임을 저장하는 동안 뒤로 가도 오류 없이 저장을 마치고 이 화면에 머문다', (tester) async {
    final saving = Completer<Either<Exception, void>>();
    when(() => userUseCase.getCurrentUser())
        .thenAnswer((_) async => right(newUser));
    when(() => userUseCase.updateUser(uid: newUser.id, nickname: '새닉네임'))
        .thenAnswer((_) => saving.future);
    await openApp(tester);
    await tapText(tester, '다음');
    await tester.enterText(find.byType(TextField), '새닉네임');
    await tester.pump();
    await tester.tap(find.text('다음').last);
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(consentGuide), findsOneWidget);
    saving.complete(right(null));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(consentGuide), findsOneWidget);
    verify(() => userUseCase.updateUser(uid: newUser.id, nickname: '새닉네임'))
        .called(1);
  });
}
