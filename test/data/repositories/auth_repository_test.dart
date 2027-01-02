import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/common/exceptions/auth_exceptions.dart';
import 'package:studio_chance/data/data_sources/auth_data_source.dart';
import 'package:studio_chance/data/models/auth_model.dart';
import 'package:studio_chance/data/repositories/auth_repository_impl.dart';

import '../../helpers/either_expectations.dart';
import '../../helpers/mocks.dart';

void main() {
  late AuthRepositoryImpl repository;
  late MockAuthDataSource mockAuthDs;
  late List<String> recordedReasons;

  const appleToken = AppleAuthorizationCode('code-123');

  setUpAll(() {
    registerFallbackValue(appleToken);
  });

  setUp(() {
    mockAuthDs = MockAuthDataSource();
    recordedReasons = [];
    repository = AuthRepositoryImpl(
      authDataSource: mockAuthDs,
      recordNonFatalError: (error, stackTrace, reason) async {
        recordedReasons.add(reason);
      },
    );
  });

  group('로그인 실패', () {
    Future<void> failGoogleWith(Exception error) async {
      when(() => mockAuthDs.signInWithGoogle()).thenThrow(error);
      expect(expectLeft(await repository.signInWithGoogle()), same(error));
    }

    // 모든 사용자가 로그인하지 못하는데 문의가 오기 전에는 알 수 없다
    test('콘솔이나 앱 설정이 잘못된 오류는 기록한다', () async {
      await failGoogleWith(
        AuthUnknownException(message: '', code: 'clientConfigurationError'),
      );
      await failGoogleWith(
        AuthOperationNotAllowedException(
          message: '',
          code: 'operation-not-allowed',
        ),
      );
      when(() => mockAuthDs.signInWithApple()).thenThrow(
        AuthInvalidCredentialException(message: '', code: 'invalid-credential'),
      );
      expectLeft(await repository.signInWithApple());

      expect(recordedReasons, hasLength(3));
    });

    test('Firebase가 앱을 거부한 오류도 기록한다', () async {
      const codes = [
        'app-not-authorized',
        'invalid-cert-hash',
        'invalid-api-key',
        'internal-error',
      ];
      for (final code in codes) {
        await failGoogleWith(AuthUnknownException(message: '', code: code));
      }

      expect(recordedReasons, hasLength(codes.length));
    });

    test('사용자나 네트워크 때문에 나는 오류는 기록하지 않는다', () async {
      await failGoogleWith(AuthCancelledException(message: '취소'));
      await failGoogleWith(AuthNetworkException(message: '네트워크 오류'));
      await failGoogleWith(AuthUserDisabledException(message: '사용 중지'));
      await failGoogleWith(
        AuthUnknownException(message: '', code: 'interrupted'),
      );

      expect(recordedReasons, isEmpty);
    });
  });

  // 사용자 문서를 정리한 뒤라 계정이 반만 지워진 채 남는다
  test('Auth 계정을 지우지 못하면 기록하고 실패를 알린다', () async {
    final error = AuthUnknownException(message: '', code: 'internal-error');
    when(() => mockAuthDs.deleteAuth()).thenThrow(error);

    expect(expectLeft(await repository.delete()), same(error));
    expect(recordedReasons, hasLength(1));
  });

  group('prepareDeletion', () {
    test('Google로 재인증하면 revoke 없이 성공한다', () async {
      when(() => mockAuthDs.reauthenticate()).thenAnswer((_) async => null);

      final result = await repository.prepareDeletion();

      expectRight(result);
      verifyNever(() => mockAuthDs.revokeAppleToken(any()));
    });

    test('Apple로 재인증하면 받은 값으로 revoke한다', () async {
      when(() => mockAuthDs.reauthenticate())
          .thenAnswer((_) async => appleToken);
      when(() => mockAuthDs.revokeAppleToken(any())).thenAnswer((_) async {});

      final result = await repository.prepareDeletion();

      expectRight(result);
      verify(() => mockAuthDs.revokeAppleToken(appleToken)).called(1);
      expect(recordedReasons, isEmpty);
    });

    test('재인증이 실패하면 left를 반환하고 revoke하지 않는다', () async {
      when(() => mockAuthDs.reauthenticate())
          .thenThrow(AuthRequiresRecentLoginException(message: '재인증 필요'));

      final result = await repository.prepareDeletion();

      expect(expectLeft(result), isA<AuthRequiresRecentLoginException>());
      verifyNever(() => mockAuthDs.revokeAppleToken(any()));
    });

    test('revoke 중 취소하면 계정 삭제를 멈춘다', () async {
      when(() => mockAuthDs.reauthenticate())
          .thenAnswer((_) async => appleToken);
      when(() => mockAuthDs.revokeAppleToken(any()))
          .thenThrow(AuthCancelledException(message: '취소'));

      final result = await repository.prepareDeletion();

      expect(expectLeft(result), isA<AuthCancelledException>());
      expect(recordedReasons, isEmpty);
    });

    test('revoke 중 네트워크 오류면 계정 삭제를 멈춘다', () async {
      when(() => mockAuthDs.reauthenticate())
          .thenAnswer((_) async => appleToken);
      when(() => mockAuthDs.revokeAppleToken(any()))
          .thenThrow(AuthNetworkException(message: '네트워크 오류'));

      final result = await repository.prepareDeletion();

      expect(expectLeft(result), isA<AuthNetworkException>());
      expect(recordedReasons, isEmpty);
    });

    // Firebase 콘솔의 Apple 설정 오류처럼 계속 반복되는 실패로 계정 삭제가 막히지 않게 한다
    test('그 밖의 revoke 실패는 기록하고 계정 삭제를 계속한다', () async {
      when(() => mockAuthDs.reauthenticate())
          .thenAnswer((_) async => appleToken);
      when(() => mockAuthDs.revokeAppleToken(any()))
          .thenThrow(AuthUnknownException(message: 'invalid_client'));

      final result = await repository.prepareDeletion();

      expectRight(result);
      expect(recordedReasons, hasLength(1));
    });

    test('Crashlytics 기록이 실패해도 계정 삭제를 계속한다', () async {
      repository = AuthRepositoryImpl(
        authDataSource: mockAuthDs,
        recordNonFatalError: (error, stackTrace, reason) async =>
            throw Exception('Crashlytics 오류'),
      );
      when(() => mockAuthDs.reauthenticate())
          .thenAnswer((_) async => appleToken);
      when(() => mockAuthDs.revokeAppleToken(any()))
          .thenThrow(AuthUnknownException(message: 'invalid_client'));

      final result = await repository.prepareDeletion();

      expectRight(result);
    });
  });

  group('reauthenticateAndRevokeApple', () {
    void stubReauthenticate() {
      when(() => mockAuthDs.reauthenticate(provider: SocialProvider.apple))
          .thenAnswer((_) async => appleToken);
    }

    test('Apple로 재인증해 받은 값으로 revoke한다', () async {
      stubReauthenticate();
      when(() => mockAuthDs.revokeAppleToken(any())).thenAnswer((_) async {});

      expectRight(await repository.reauthenticateAndRevokeApple());

      verifyInOrder([
        () => mockAuthDs.reauthenticate(provider: SocialProvider.apple),
        () => mockAuthDs.revokeAppleToken(appleToken),
      ]);
      expect(recordedReasons, isEmpty);
    });

    test('재인증을 취소하면 revoke하지 않는다', () async {
      when(() => mockAuthDs.reauthenticate(provider: SocialProvider.apple))
          .thenThrow(AuthCancelledException());

      final result = await repository.reauthenticateAndRevokeApple();

      expect(expectLeft(result), isA<AuthCancelledException>());
      verifyNever(() => mockAuthDs.revokeAppleToken(any()));
    });

    test('네트워크 오류로 revoke하지 못하면 기록하지 않고 실패한다', () async {
      stubReauthenticate();
      when(() => mockAuthDs.revokeAppleToken(any()))
          .thenThrow(AuthNetworkException(message: '네트워크 오류'));

      final result = await repository.reauthenticateAndRevokeApple();

      expect(expectLeft(result), isA<AuthNetworkException>());
      expect(recordedReasons, isEmpty);
    });

    // 계정 삭제와 달리 넘어가지 않는다. 원래 예외로 돌려주면 화면이 다시 로그인하라고 안내한다
    test('설정 오류로 revoke하지 못하면 원래 예외를 기록하고 서버 오류로 실패한다', () async {
      final recordedErrors = <Object>[];
      repository = AuthRepositoryImpl(
        authDataSource: mockAuthDs,
        recordNonFatalError: (error, stackTrace, reason) async =>
            recordedErrors.add(error),
      );
      stubReauthenticate();
      final error = AuthInvalidCredentialException(
        message: 'HttpMetadata{status=400}',
        code: 'invalid-credential',
      );
      when(() => mockAuthDs.revokeAppleToken(any())).thenThrow(error);

      final result = await repository.reauthenticateAndRevokeApple();

      expect(expectLeft(result), isA<AuthOperationNotAllowedException>());
      expect(recordedErrors, [same(error)]);
    });
  });

  group('refreshLinkedProviders', () {
    test('서버에서 새로 받은 뒤의 상태를 돌려주고, 지원하지 않는 제공자는 뺀다', () async {
      var authProviders = ['google.com', 'apple.com'];
      when(() => mockAuthDs.getCurrentUser()).thenAnswer(
        (_) => AuthModel(uid: 'user-123', authProviders: authProviders),
      );
      // 다른 기기에서 Google을 해제한 상태를 받는다
      when(() => mockAuthDs.reload())
          .thenAnswer((_) async => authProviders = ['password', 'apple.com']);

      final result = await repository.refreshLinkedProviders();

      expect(expectRight(result), [SocialProvider.apple]);
    });

    test('서버에서 받지 못하면 기기에 남은 상태를 돌려주지 않고 실패한다', () async {
      when(() => mockAuthDs.reload())
          .thenThrow(AuthNetworkException(message: '네트워크 오류'));

      final result = await repository.refreshLinkedProviders();

      expect(expectLeft(result), isA<AuthNetworkException>());
    });
  });

  group('isSessionValid', () {
    test('토큰을 새로 받으면 유효하다', () async {
      when(() => mockAuthDs.refreshIdToken()).thenAnswer((_) async {});

      expect(expectRight(await repository.isSessionValid()), isTrue);
    });

    test('계정이 삭제·정지되었거나 세션이 끊겼으면 유효하지 않다', () async {
      for (final error in [
        AuthUserNotFoundException(message: ''),
        AuthUserDisabledException(message: ''),
        AuthInvalidCredentialException(message: ''),
      ]) {
        when(() => mockAuthDs.refreshIdToken()).thenThrow(error);

        expect(expectRight(await repository.isSessionValid()), isFalse);
      }
    });

    test('네트워크 오류처럼 알 수 없으면 실패한다', () async {
      for (final error in [
        AuthNetworkException(message: ''),
        AuthUnknownException(message: ''),
      ]) {
        when(() => mockAuthDs.refreshIdToken()).thenThrow(error);

        expect(expectLeft(await repository.isSessionValid()), same(error));
      }
    });
  });
}
