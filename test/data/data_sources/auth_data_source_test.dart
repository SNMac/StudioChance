import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/common/exceptions/auth_exceptions.dart';
import 'package:studio_chance/data/data_sources/auth_data_source.dart';

class _MockFirebaseAuth extends Mock implements FirebaseAuth {}

class _MockUser extends Mock implements User {}

class _MockUserCredential extends Mock implements UserCredential {}

void main() {
  setUpAll(() => registerFallbackValue(AppleAuthProvider()));

  group('reauthProviderOf', () {
    test('Google만 연동되어 있으면 Google로 재인증한다', () {
      expect(reauthProviderOf(['google.com']), SocialProvider.google);
    });

    test('Apple만 연동되어 있으면 Apple로 재인증한다', () {
      expect(reauthProviderOf(['apple.com']), SocialProvider.apple);
    });

    // Apple revoke에 필요한 값을 재인증 한 번으로 얻는다 (ADR-0005)
    test('둘 다 연동되어 있으면 순서와 관계없이 Apple로 재인증한다', () {
      expect(
        reauthProviderOf(['google.com', 'apple.com']),
        SocialProvider.apple,
      );
      expect(
        reauthProviderOf(['apple.com', 'google.com']),
        SocialProvider.apple,
      );
    });

    test('지원하지 않는 제공자뿐이면 null', () {
      expect(reauthProviderOf(['password']), isNull);
    });
  });

  // Google은 GoogleSignIn 싱글턴을 거치므로 Apple 경로로 검증한다
  group('소셜 계정 연동·해제', () {
    late _MockUser user;
    late FirebaseAuthDataSource dataSource;

    setUp(() {
      final auth = _MockFirebaseAuth();
      user = _MockUser();
      when(() => auth.currentUser).thenReturn(user);
      dataSource = FirebaseAuthDataSource(auth);
    });

    test('연동은 로그인(signInWith-)이 아니라 현재 사용자에 묶는다', () async {
      when(() => user.linkWithProvider(any()))
          .thenAnswer((_) async => _MockUserCredential());

      await dataSource.linkProvider(SocialProvider.apple);

      final provider =
          verify(() => user.linkWithProvider(captureAny())).captured.single
              as AppleAuthProvider;
      expect(provider.scopes, containsAll(['email', 'name']));
    });

    test('해제는 그 제공자의 ID로 한다', () async {
      when(() => user.unlink(any())).thenAnswer((_) async => user);

      await dataSource.unlinkProvider(SocialProvider.google);

      verify(() => user.unlink('google.com')).called(1);
    });

    Future<Object?> linkErrorOf(String code) async {
      when(() => user.linkWithProvider(any()))
          .thenThrow(FirebaseAuthException(code: code));
      try {
        await dataSource.linkProvider(SocialProvider.apple);
        return null;
      } catch (e) {
        return e;
      }
    }

    test(
      '이미 다른 계정으로 가입된 소셜 계정이면 AuthCredentialAlreadyInUseException',
      () async {
        expect(
          await linkErrorOf('credential-already-in-use'),
          isA<AuthCredentialAlreadyInUseException>(),
        );
      },
    );

    // 문의 메일에 원본 코드가 남아야 설정 오류를 알아볼 수 있다. 오류 변환은 Google과 Apple이 함께 쓴다
    test('Google 로그인 오류는 원본 코드를 남긴다', () async {
      when(() => user.linkWithProvider(any())).thenThrow(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.providerConfigurationError,
        ),
      );

      await expectLater(
        dataSource.linkProvider(SocialProvider.apple),
        throwsA(
          isA<AuthUnknownException>().having(
            (e) => e.code,
            'code',
            'providerConfigurationError',
          ),
        ),
      );
    });

    test('로그인 창을 닫으면 플랫폼과 관계없이 취소로 본다', () async {
      expect(await linkErrorOf('canceled'), isA<AuthCancelledException>());
      expect(
        await linkErrorOf('web-context-canceled'),
        isA<AuthCancelledException>(),
      );
    });

    test('연결되지 않은 계정으로 재인증하면 AuthUserMismatchException', () async {
      when(() => user.providerData).thenReturn([]);
      when(() => user.reauthenticateWithProvider(any()))
          .thenThrow(FirebaseAuthException(code: 'user-mismatch'));

      await expectLater(
        dataSource.reauthenticate(provider: SocialProvider.apple),
        throwsA(isA<AuthUserMismatchException>()),
      );
    });
  });

  group('refreshIdToken', () {
    late _MockUser user;
    late FirebaseAuthDataSource dataSource;

    setUp(() {
      final auth = _MockFirebaseAuth();
      user = _MockUser();
      when(() => auth.currentUser).thenReturn(user);
      dataSource = FirebaseAuthDataSource(auth);
    });

    test('기기에 있는 토큰을 쓰지 않고 서버에서 새로 받는다', () async {
      when(() => user.getIdToken(any())).thenAnswer((_) async => 'token');

      await dataSource.refreshIdToken();

      verify(() => user.getIdToken(true)).called(1);
    });

    Future<void> expectError<E extends Exception>(String code) async {
      when(() => user.getIdToken(any()))
          .thenThrow(FirebaseAuthException(code: code));
      await expectLater(dataSource.refreshIdToken(), throwsA(isA<E>()));
    }

    test('계정이 없거나 세션이 끊긴 오류를 네트워크 오류와 구분한다', () async {
      await expectError<AuthUserNotFoundException>('user-not-found');
      await expectError<AuthUserDisabledException>('user-disabled');
      await expectError<AuthInvalidCredentialException>('user-token-expired');
      await expectError<AuthInvalidCredentialException>('invalid-user-token');
      await expectError<AuthNetworkException>('network-request-failed');
    });
  });
}
