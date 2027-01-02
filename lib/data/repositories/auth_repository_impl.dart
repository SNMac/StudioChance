import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:google_sign_in/google_sign_in.dart'
    show GoogleSignInExceptionCode;
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/common/exceptions/auth_exceptions.dart';
import 'package:studio_chance/common/utils/exception_utils.dart';
import 'package:studio_chance/data/data_sources/auth_data_source.dart';
import 'package:studio_chance/data/data_sources/non_fatal_error_recorder.dart';
import 'package:studio_chance/domain/entities/auth_info.dart';
import 'package:studio_chance/domain/repository_interfaces/auth_repository.dart';

part 'auth_repository_impl.g.dart';

/// [AuthUnknownException]으로 오는 오류 중 콘솔이나 앱 설정을 고쳐야 풀리는 코드
final _misconfiguredCodes = {
  GoogleSignInExceptionCode.clientConfigurationError.name,
  GoogleSignInExceptionCode.providerConfigurationError.name,
  // Firebase에 등록한 앱 ID나 서명 지문, API 키 제한이 앱과 맞지 않는다
  'app-not-authorized',
  'invalid-cert-hash',
  'invalid-api-key',
  // 서버가 거부한 이유를 SDK가 분류하지 못했다
  'internal-error',
};

class AuthRepositoryImpl implements AuthRepository {
  final Logger _logger = Logger();

  final AuthDataSource _authDataSource;
  final NonFatalErrorRecorder _recordNonFatalError;

  AuthRepositoryImpl({
    required this._authDataSource,
    required this._recordNonFatalError,
  });

  @override
  Stream<AuthInfo?> authStateChanges() {
    return _authDataSource.authStateChanges().map((model) => model?.toEntity());
  }

  @override
  Future<Either<Exception, AuthInfo>> signInWithGoogle() async {
    try {
      final authModel = await _authDataSource.signInWithGoogle();
      return right(authModel.toEntity());
    } catch (e, stackTrace) {
      _logger.e('Google 로그인 실패');
      _recordIfMisconfigured(e, stackTrace, 'Google 로그인 설정 오류');
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, AuthInfo>> signInWithApple() async {
    try {
      final authModel = await _authDataSource.signInWithApple();
      return right(authModel.toEntity());
    } catch (e, stackTrace) {
      _logger.e('Apple 로그인 실패');
      _recordIfMisconfigured(e, stackTrace, 'Apple 로그인 설정 오류');
      return left(toException(e));
    }
  }

  /// 콘솔이나 앱 설정이 잘못되면 모든 사용자가 로그인하지 못한다. 문의를 기다리지 않고 알 수 있게
  /// 남긴다 (ADR-0010)
  ///
  /// Android에서 서명 지문(SHA)을 등록하지 않은 경우처럼 사용자가 취소한 것과 같은 코드로 오는
  /// 설정 오류는 구분할 수 없어 남지 않는다 (google_sign_in_android README "Troubleshooting")
  void _recordIfMisconfigured(Object e, StackTrace stackTrace, String reason) {
    final isMisconfigured = switch (e) {
      AuthOperationNotAllowedException() ||
      AuthInvalidCredentialException() ||
      AuthMethodNotSupportedException() => true,
      AuthUnknownException(:final code) => _misconfiguredCodes.contains(code),
      _ => false,
    };
    if (!isMisconfigured) return;
    unawaited(
      _recordNonFatalError.tryRecord(RedactedError(e), stackTrace, reason),
    );
  }

  @override
  Future<void> signOut() async {
    try {
      await _authDataSource.signOut();
    } catch (e) {
      // 로그아웃에 실패하더라도 앱에선 로그아웃 상태로 간주
      _logger.e('로그아웃 수행 실패');
    }
  }

  @override
  Future<Either<Exception, void>> prepareDeletion() async {
    final AppleRevokeToken? appleRevokeToken;
    try {
      appleRevokeToken = await _authDataSource.reauthenticate();
    } catch (e) {
      _logger.e('계정 삭제 전 재인증 실패');
      return left(toException(e));
    }
    if (appleRevokeToken == null) return right(null);

    final revoked = await _revokeAppleToken(
      appleRevokeToken,
      failureReason: 'Apple revoke 실패 (계정 삭제는 계속)',
    );
    return revoked.fold(
      (error) => _isInterruption(error) ? left(error) : right(null),
      right,
    );
  }

  @override
  Future<Either<Exception, void>> reauthenticateAndRevokeApple() async {
    final AppleRevokeToken? appleRevokeToken;
    try {
      appleRevokeToken = await _authDataSource.reauthenticate(
        provider: SocialProvider.apple,
      );
    } catch (e) {
      _logger.e('Apple 연동 해제 전 재인증 실패');
      return left(toException(e));
    }
    if (appleRevokeToken == null) {
      return left(
        AuthUnknownException(message: 'Apple로 재인증했지만 revoke에 쓸 값이 없습니다.'),
      );
    }

    final revoked = await _revokeAppleToken(
      appleRevokeToken,
      failureReason: 'Apple revoke 실패 (연동 해제를 멈춤)',
    );
    // 방금 재인증했으므로 다시 로그인해도 풀리지 않는다. 원래 예외의 '다시 로그인해 주세요' 같은
    // 안내가 나오지 않게 바꾼다
    return revoked.mapLeft(
      (error) => _isInterruption(error)
          ? error
          : AuthOperationNotAllowedException(
              message: 'Apple revoke 실패: ${errorCodeOf(error)}',
            ),
    );
  }

  /// Apple 토큰을 revoke한다. 취소·네트워크 오류가 아닌 실패는 [failureReason]으로 기록한다
  Future<Either<Exception, void>> _revokeAppleToken(
    AppleRevokeToken token, {
    required String failureReason,
  }) async {
    try {
      await _authDataSource.revokeAppleToken(token);
      return right(null);
    } catch (e, stackTrace) {
      final exception = toException(e);
      if (_isInterruption(exception)) {
        _logger.e('Apple revoke 중단');
      } else {
        _logger.e(failureReason);
        await _recordNonFatalError.tryRecord(e, stackTrace, failureReason);
      }
      return left(exception);
    }
  }

  /// 다시 시도하면 되는 실패(취소·네트워크 오류)인지
  bool _isInterruption(Exception error) =>
      error is AuthCancelledException || error is AuthNetworkException;

  @override
  Future<Either<Exception, void>> delete() async {
    try {
      await _authDataSource.deleteAuth();
      return right(null);
    } catch (e, stackTrace) {
      _logger.e('Auth 계정 삭제 실패');
      // 사용자 문서는 이미 정리한 뒤라 계정이 반만 지워진 채 남는다. 네트워크 오류여도 남긴다
      await _recordNonFatalError.tryRecord(
        RedactedError(e),
        stackTrace,
        '계정 삭제 중 Auth 계정을 지우지 못함',
      );
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, void>> reauthenticate({
    SocialProvider? provider,
  }) async {
    try {
      await _authDataSource.reauthenticate(provider: provider);
      return right(null);
    } catch (e) {
      _logger.e('재인증 수행 실패');
      return left(toException(e));
    }
  }

  @override
  List<SocialProvider> getLinkedProviders() => SocialProvider.fromIds(
    _authDataSource.getCurrentUser()?.authProviders ?? const [],
  );

  @override
  Future<Either<Exception, List<SocialProvider>>>
  refreshLinkedProviders() async {
    try {
      await _authDataSource.reload();
      return right(getLinkedProviders());
    } catch (e) {
      _logger.e('연동된 소셜 계정 조회 실패');
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, bool>> isSessionValid() async {
    try {
      await _authDataSource.refreshIdToken();
      return right(true);
    } catch (e) {
      if (e is AuthUserNotFoundException ||
          e is AuthUserDisabledException ||
          e is AuthInvalidCredentialException) {
        _logger.w('서버가 이 기기의 로그인을 더는 받아 주지 않음');
        return right(false);
      }
      _logger.e('로그인이 유효한지 확인 실패');
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, void>> linkProvider(SocialProvider provider) async {
    try {
      await _authDataSource.linkProvider(provider);
      return right(null);
    } catch (e) {
      _logger.e('소셜 계정 연동 실패');
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, void>> unlinkProvider(
    SocialProvider provider,
  ) async {
    try {
      await _authDataSource.unlinkProvider(provider);
      return right(null);
    } catch (e) {
      _logger.e('소셜 계정 연동 해제 실패');
      return left(toException(e));
    }
  }
}

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) {
  final authDataSource = ref.watch(authDataSourceProvider);

  return AuthRepositoryImpl(
    authDataSource: authDataSource,
    recordNonFatalError: recordNonFatalErrorToCrashlytics,
  );
}
