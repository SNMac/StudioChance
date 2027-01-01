import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/domain/entities/auth_info.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/use_cases/auth_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/sign_in/controllers/sign_in_controller.dart';

import '../../helpers/fake_entities.dart';
import '../../helpers/mocks.dart';

void main() {
  const authInfo = AuthInfo(
    uid: 'user-123',
    email: 'test@example.com',
    displayName: '테스트 유저',
    authProviders: ['google'],
  );
  final user = fakeUser.copyWith(
    agreedNoticeVersions: {ConsentType.terms: ConsentType.terms.noticeVersion},
  );

  late MockAuthUseCase authUseCase;
  late ProviderContainer container;
  late ProviderSubscription<AsyncValue<User?>> signInScreen;

  /// 로그인은 되지만 사용자 정보를 읽지 못할지
  late bool isFailing;

  /// 로그인 화면을 연다. 자동 재시도는 앱처럼 켜져 있다
  Future<void> openSignIn(WidgetTester tester) async {
    final authStates = StreamController<AuthInfo?>();
    addTearDown(authStates.close);
    Either<Exception, User> loadUser() =>
        isFailing ? left(UserNetworkException(message: '오프라인')) : right(user);

    authUseCase = MockAuthUseCase();
    when(() => authUseCase.authStateChanges())
        .thenAnswer((_) => authStates.stream);
    when(() => authUseCase.fetchOrCreateUser(authInfo))
        .thenAnswer((_) async => loadUser());
    // Firebase는 로그인한 계정이 바뀔 때만 알린다. 같은 계정으로 다시 로그인하면 알리지 않는다
    var isSignedIn = false;
    when(() => authUseCase.signInWithGoogle()).thenAnswer((_) async {
      if (!isSignedIn) authStates.add(authInfo);
      isSignedIn = true;
      return loadUser();
    });

    container = ProviderContainer(
      overrides: [authUseCaseProvider.overrideWithValue(authUseCase)],
    );
    addTearDown(container.dispose);
    container.listen(appAuthControllerProvider, (_, _) {});
    signInScreen = container.listen(signInControllerProvider, (_, _) {});
    authStates.add(null);
    await tester.pump(const Duration(milliseconds: 10));
  }

  Future<void> signIn(WidgetTester tester) async {
    await container.read(signInControllerProvider.notifier).signInWithGoogle();
    await tester.pump(const Duration(milliseconds: 10));
  }

  AppStatus? status() => container.read(appAuthControllerProvider).value;

  testWidgets('사용자 정보를 읽지 못해 재시도까지 끝난 뒤에도 다시 로그인하면 들어간다', (tester) async {
    isFailing = true;
    await openSignIn(tester);
    await signIn(tester);
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(status(), AppStatus.error);

    isFailing = false;
    await signIn(tester);

    expect(status(), AppStatus.authenticated);
  });

  testWidgets('로그인에 성공하면 사용자 정보를 한 번만 읽고 들어간다', (tester) async {
    isFailing = false;
    await openSignIn(tester);
    await signIn(tester);

    expect(status(), AppStatus.authenticated);
    verify(() => authUseCase.fetchOrCreateUser(authInfo)).called(1);
  });

  testWidgets('로그인이 끝나기 전에 화면이 닫혀도 사용자 정보를 다시 읽고 들어간다', (tester) async {
    isFailing = true;
    await openSignIn(tester);
    await signIn(tester);
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(status(), AppStatus.error);
    final request = Completer<Either<Exception, User>>();
    when(() => authUseCase.signInWithGoogle())
        .thenAnswer((_) => request.future);

    isFailing = false;
    final result = container
        .read(signInControllerProvider.notifier)
        .signInWithGoogle();
    signInScreen.close();
    await tester.pump(const Duration(milliseconds: 10));
    request.complete(right(user));
    await result;
    await tester.pump(const Duration(milliseconds: 10));

    expect(status(), AppStatus.authenticated);
  });

  testWidgets('Apple 로그인이 끝나기 전에 화면이 닫혀도 오류 없이 끝난다', (tester) async {
    isFailing = false;
    await openSignIn(tester);
    final request = Completer<Either<Exception, User>>();
    when(() => authUseCase.signInWithApple()).thenAnswer((_) => request.future);

    final result = container
        .read(signInControllerProvider.notifier)
        .signInWithApple();
    signInScreen.close();
    await tester.pump(const Duration(milliseconds: 10));
    request.complete(right(user));

    await expectLater(result, completes);
  });
}
