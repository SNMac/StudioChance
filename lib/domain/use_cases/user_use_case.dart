import 'package:fpdart/fpdart.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/domain/repository_interfaces/user_repository.dart';
import 'package:studio_chance/domain/use_cases/use_case_helpers.dart';

abstract interface class UserUseCase {
  /// 현재 로그인된 사용자 정보 반환
  /// - 로그인 상태가 아니거나 DB에 정보가 없으면 null 반환
  Future<Either<Exception, User?>> getCurrentUser();

  /// 내 점포 전체(승인 대기 포함)를 지켜본다. 점포의 관리자가 바꾼 것도 온다.
  /// 바뀐 것이 없어도 다시 올 수 있다
  Stream<List<UserStoreInfo>> watchStoreInfos(String uid);

  /// 사용자 프로필 정보 업데이트
  Future<Either<Exception, void>> updateUser({
    required String uid,
    String? nickname,
  });

  /// 내 점포 색상·점포 메모 수정 — 넘긴 값만 바꾼다
  Future<Either<Exception, void>> updateStoreInfo({
    required String uid,
    required String storeId,
    StoreColor? color,
    String? memo,
  });

  /// 내 점포 별명 저장. 비어 있으면 점포 별명을 지운다. 점포 이름이 내 다른 점포와 겹치면
  /// 지울 수 없다 (`StoreAliasRequiredException`). 검증 규칙은 `normalizeStoreAlias`
  Future<Either<Exception, void>> updateStoreAlias({
    required String uid,
    required String storeId,
    required String alias,
  });
}

class UserUseCaseImpl implements UserUseCase {
  final UserRepository _repository;

  const UserUseCaseImpl(this._repository);

  @override
  Future<Either<Exception, User?>> getCurrentUser() {
    return _repository.getCurrentUser();
  }

  @override
  Stream<List<UserStoreInfo>> watchStoreInfos(String uid) =>
      _repository.watchStoreInfos(uid);

  @override
  Future<Either<Exception, void>> updateUser({
    required String uid,
    String? nickname,
  }) {
    return _repository.updateUser(uid: uid, nickname: nickname);
  }

  @override
  Future<Either<Exception, void>> updateStoreInfo({
    required String uid,
    required String storeId,
    StoreColor? color,
    String? memo,
  }) {
    return _repository.updateStoreInfo(
      uid: uid,
      storeId: storeId,
      color: color,
      memo: memo,
    );
  }

  @override
  Future<Either<Exception, void>> updateStoreAlias({
    required String uid,
    required String storeId,
    required String alias,
  }) {
    return getCurrentUserOrThrow(_repository)
        .flatMap(
          (currentUser) => TaskEither.fromEither(
            normalizeStoreAlias(
              alias,
              currentUser: currentUser,
              storeId: storeId,
              storeName: currentUser.storeInfoOf(storeId)?.name,
            ),
          ),
        )
        .flatMap(
          (normalizedAlias) => TaskEither(
            () => _repository.updateStoreAlias(
              uid: uid,
              storeId: storeId,
              alias: normalizedAlias,
            ),
          ),
        )
        .run();
  }
}
