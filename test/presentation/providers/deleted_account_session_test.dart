import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/common/utils/crash_context.dart';
import 'package:studio_chance/domain/entities/auth_info.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/use_cases/auth_use_case.dart';
import 'package:studio_chance/domain/use_cases/auth_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

import '../../helpers/fake_crash_context.dart';
import '../../helpers/fake_entities.dart';
import '../../helpers/mocks.dart';

/// 다른 기기에서 삭제한 계정으로 로그인되어 있는 기기 (ADR-0005)
///
/// 사용자 정보 로딩과 실제 `AuthUseCaseImpl`을 함께 확인한다
void main() {
  setUpAll(() => registerFallbackValue(FakeAuthInfo()));

  late MockAuthRepository authRepository;
  late MockUserRepository userRepository;
  late StreamController<AuthInfo?> authEvents;
  late ProviderContainer container;
  late List<AsyncValue<User?>> userStates;

  void startApp() {
    AuthInfo? signedIn = fakeAuthInfo;
    authEvents = StreamController.broadcast();
    addTearDown(authEvents.close);
    authRepository = MockAuthRepository();
    userRepository = MockUserRepository();
    // Firebase Auth처럼 구독하면 지금 상태부터 보낸다
    when(() => authRepository.authStateChanges()).thenAnswer((_) async* {
      yield signedIn;
      yield* authEvents.stream;
    });
    // 로그아웃이 끝난 뒤에 이벤트가 온다
    when(() => authRepository.signOut()).thenAnswer((_) async {
      signedIn = null;
      Timer(const Duration(milliseconds: 20), () => authEvents.add(null));
    });
    final notificationRepository = MockNotificationRepository();
    when(() => notificationRepository.unregister()).thenAnswer((_) async {});
    final useCase = AuthUseCaseImpl(
      authRepository: authRepository,
      userRepository: userRepository,
      notificationRepository: notificationRepository,
      storeUseCase: MockStoreUseCase(),
    );
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        crashContextProvider.overrideWithValue(FakeCrashContext()),
        authUseCaseProvider.overrideWithValue(useCase),
      ],
    );
    addTearDown(container.dispose);
    userStates = [];
    container.listen(
      currentUserProvider,
      (_, next) => userStates.add(next),
      fireImmediately: true,
    );
    container.listen(appAuthControllerProvider, (_, _) {});
  }

  void answerAccountDeleted({required bool isSessionValid}) {
    when(() => userRepository.fetchOrCreateUser(any()))
        .thenAnswer((_) async => left(UserAccountDeletedException()));
    when(() => authRepository.isSessionValid())
        .thenAnswer((_) async => right(isSessionValid));
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 100));

  // 스플래시는 사용자 정보가 오류면 '사용자 정보를 불러오지 못했습니다'를 보인다
  test('앱을 켜면 오류를 거치지 않고 로그아웃한 상태가 된다', () async {
    startApp();
    answerAccountDeleted(isSessionValid: false);

    await settle();

    expect(userStates.where((state) => state.hasError), isEmpty);
    expect(
      container.read(appAuthControllerProvider).value,
      AppStatus.unauthenticated,
    );
  });

  test('쓰는 중에 다른 기기에서 삭제하면 로그인 정보가 지워진 것을 확인한 뒤 로그아웃한다', () async {
    startApp();
    when(() => userRepository.fetchOrCreateUser(any()))
        .thenAnswer((_) async => right(fakeUser));
    await settle();

    // 사용자 문서는 정리했지만 로그인 정보는 아직 지우지 않았다
    answerAccountDeleted(isSessionValid: true);
    container.invalidate(currentUserProvider);
    await settle();
    expect(container.read(currentUserProvider).value, fakeUser);
    verifyNever(() => authRepository.signOut());
    verifyNever(
      () => userRepository.fetchOrCreateUser(any(), startOverIfDeleted: true),
    );

    answerAccountDeleted(isSessionValid: false);
    container.invalidate(currentUserProvider);
    await settle();

    expect(container.read(currentUserProvider).value, isNull);
    expect(
      container.read(appAuthControllerProvider).value,
      AppStatus.unauthenticated,
    );
  });
}
