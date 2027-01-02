import 'package:fpdart/fpdart.dart';

import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/domain/entities/auth_info.dart';

abstract interface class AuthRepository {
  /// 인증 상태 변경 `Stream`
  Stream<AuthInfo?> authStateChanges();

  /// Google 로그인
  Future<Either<Exception, AuthInfo>> signInWithGoogle();

  /// Apple 로그인
  Future<Either<Exception, AuthInfo>> signInWithApple();

  /// 로그아웃
  Future<void> signOut();

  /// 계정 삭제 준비: 재인증 후 Apple이 연동되어 있으면 Apple 토큰을 revoke한다
  /// - 계정 삭제의 어떤 쓰기보다 먼저 호출한다. left이면 아무것도 바뀌지 않은 상태다
  /// - 재인증 실패, revoke 중 취소·네트워크 오류는 left
  /// - 그 밖의 revoke 실패는 기록만 하고 right — 우리 쪽 설정 오류로 계정 삭제가
  ///   막히지 않게 한다 (ADR-0005)
  Future<Either<Exception, void>> prepareDeletion();

  /// 계정 삭제의 마지막 단계: Firebase Auth 계정을 지운다 ([prepareDeletion] 이후)
  Future<Either<Exception, void>> delete();

  /// 재인증. [provider]를 생략하면 연동된 제공자 중에서 고른다
  Future<Either<Exception, void>> reauthenticate({SocialProvider? provider});

  /// 현재 계정에 연동된 소셜 계정. 로그인하지 않았으면 빈 목록
  /// - 기기가 아는 값이다. 다른 기기에서 바꾼 것까지 보려면 [refreshLinkedProviders]를 쓴다
  List<SocialProvider> getLinkedProviders();

  /// 서버의 최신 상태를 받아 연동된 소셜 계정을 돌려준다
  Future<Either<Exception, List<SocialProvider>>> refreshLinkedProviders();

  /// 서버가 이 기기의 로그인을 아직 받아 주는지. 계정이 삭제·정지되었거나 세션이 끊겼으면 false다
  /// - 네트워크 오류처럼 알 수 없으면 left
  Future<Either<Exception, bool>> isSessionValid();

  /// 소셜 계정 연동
  Future<Either<Exception, void>> linkProvider(SocialProvider provider);

  /// Apple로 재인증해 Apple 토큰을 revoke한다. Apple 연동을 해제하기 전에 부른다
  /// - 재인증이나 revoke가 실패하면 left. [prepareDeletion]과 달리 설정 오류여도 넘어가지 않는다
  /// - 취소·네트워크 오류가 아닌 revoke 실패는 `AuthOperationNotAllowedException`
  Future<Either<Exception, void>> reauthenticateAndRevokeApple();

  /// 소셜 계정 연동 해제. 마지막 하나인지는 확인하지 않는다
  Future<Either<Exception, void>> unlinkProvider(SocialProvider provider);
}
