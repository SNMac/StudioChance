import 'package:fpdart/fpdart.dart';

import 'package:studio_chance/domain/entities/account_consent.dart';
import 'package:studio_chance/domain/entities/auth_info.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';
import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/enums/store_color.dart';

abstract interface class UserRepository {
  /// 로그인 후 호출: DB 조회 후 없으면 생성, 있으면 갱신하여 반환
  /// - 삭제된 계정이면 아무것도 쓰지 않고 `UserAccountDeletedException`으로 실패한다.
  ///   [startOverIfDeleted]가 true이면 새 사용자로 다시 만든다 (ADR-0005)
  Future<Either<Exception, User>> fetchOrCreateUser(
    AuthInfo authInfo, {
    bool startOverIfDeleted = false,
  });

  /// 현재 로그인된 사용자 정보 반환
  /// - 로그인 상태가 아니거나 DB에 정보가 없거나 삭제된 계정이면 null 반환
  Future<Either<Exception, User?>> getCurrentUser();

  /// 사용자 프로필 정보 업데이트
  Future<Either<Exception, void>> updateUser({
    required String uid,
    String? nickname,
  });

  /// 값이 true인 동의는 저장하고 false인 동의는 철회한다. 오프라인이면 실패한다 (ADR-0010)
  Future<Either<Exception, void>> saveConsents({
    required String uid,
    required Map<ConsentType, bool> agreements,
  });

  /// 사용 데이터를 모으는 이 기기의 앱 설치 ID를 계정에 남긴다. 동의를 철회하거나 계정을
  /// 삭제하면 이 ID로 모은 데이터를 지운다. 동의하지 않은 계정이거나 오프라인이면 실패한다
  Future<Either<Exception, void>> addAnalyticsInstance({
    required String uid,
    required String instanceId,
  });

  /// 계정에 저장된 동의를 지켜본다. 다른 기기에서 바꾼 것도 온다.
  /// 계정이 삭제되면 null이 온다
  Stream<AccountConsent?> watchAccountConsent(String uid);

  /// 내 점포 전체를 지켜본다. 점포의 관리자가 바꾼 것(승인·역할 변경·추방 등)도 온다.
  /// 바뀐 것이 없어도 다시 올 수 있다
  Stream<List<UserStoreInfo>> watchStoreInfos(String uid);

  /// 사용자의 점포 정보 수정 — 넘긴 값만 바꾼다
  Future<Either<Exception, void>> updateStoreInfo({
    required String uid,
    required String storeId,
    StoreColor? color,
    String? memo,
  });

  /// 점포 별명 저장 — [alias]가 null이면 점포 별명을 지운다
  Future<Either<Exception, void>> updateStoreAlias({
    required String uid,
    required String storeId,
    required String? alias,
  });

  /// 계정 삭제: 사용자 문서에 [nickname]만 남기고 나머지 정보와 기기 등록을 지운다 (ADR-0005)
  /// - 닉네임을 정하지 않은 사용자면 null이다. 소셜 계정 이름을 대신 넘기지 않는다
  Future<Either<Exception, void>> markAccountDeleted(
    String uid, {
    required String? nickname,
  });
}
