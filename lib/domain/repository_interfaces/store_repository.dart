import 'package:fpdart/fpdart.dart';

import 'package:studio_chance/domain/entities/invite_info.dart';
import 'package:studio_chance/domain/entities/invite_store_preview.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/entities/store_membership.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/common/enums/user_role.dart';

abstract interface class StoreRepository {
  /// 점포 생성
  Future<Either<Exception, Store>> createStore({
    required Store store,
    required StoreColor color,
    required String memo,
  });

  /// 점포 조회
  /// - ID로 조회. 없으면 null 반환. 삭제 예정 점포도 돌려준다 ([Store.deletedAt])
  Future<Either<Exception, Store?>> getStore(String storeId);

  /// 점포의 공간 목록 조회 (멤버의 사용자 문서는 읽지 않는다). 점포가 없으면 null.
  /// 삭제 예정 점포의 공간도 돌려준다 ([getStore]와 같다)
  Future<Either<Exception, List<SpaceOption>?>> getSpaceOptions(String storeId);

  /// 점포 멤버 구성 조회 (멤버의 사용자 문서는 읽지 않는다). 없거나 삭제 예정이면 null
  Future<Either<Exception, StoreMembership?>> getMembership(String storeId);

  /// 점포 정보 수정
  /// - [original]: 수정 폼을 연 시점의 점포. 그 뒤 다른 관리자가 설정을 먼저 저장했으면
  ///   `StoreUpdateConflictException`으로 실패하고 쓰지 않는다 (D13)
  Future<Either<Exception, void>> updateStore({
    required Store original,
    required Store store,
  });

  /// 점포 삭제 — 삭제 예정 점포로 만든다 (ADR-0007)
  Future<Either<Exception, void>> softDeleteStore(String storeId);

  /// 점포 복구 — 삭제 예정 점포를 삭제 전 상태로 되돌린다
  Future<Either<Exception, void>> restoreStore(String storeId);

  /// 영구 삭제 — 점포 문서를 바로 지운다
  Future<Either<Exception, void>> permanentlyDeleteStore(String storeId);

  /// 초대 코드 발급/재발급. 유효한 코드가 남아 있으면 발급은 그 코드를 돌려준다
  Future<Either<Exception, InviteInfo>> issueInviteCode(
    String storeId, {
    bool forceRegenerate = false,
  });

  /// 초대 코드로 가입 전 표시 정보를 조회한다. 코드가 없으면 `right(null)`.
  Future<Either<Exception, InviteStorePreview?>> getStoreByInviteCode(
    String inviteCode,
  );

  /// 가입 신청 (대기 명단 추가 + 사용자 점포 정보 저장)
  /// - [storeName]: 사용자 점포 정보의 점포 이름 캐시로 저장한다
  /// - [alias]: 점포 별명. null이면 별명 없이 저장한다
  Future<Either<Exception, void>> requestJoinStore({
    required String storeId,
    required String uid,
    required UserRole role,
    required StoreColor color,
    required String storeName,
    String? alias,
    required String memo,
  });

  /// 멤버 승인
  Future<Either<Exception, void>> approveMember({
    required String storeId,
    required String uid,
    required UserRole role,
  });

  /// 멤버 제거 (승인 대기자 거절 / 기존 멤버 추방)
  /// - `memberById`, `waitingMemberById`, `users/{uid}/storeInfos`에서 모두 제거된다.
  Future<Either<Exception, void>> removeMember({
    required String storeId,
    required String uid,
  });

  /// 멤버 권한 변경
  Future<Either<Exception, void>> updateMemberRole({
    required String storeId,
    required String uid,
    required UserRole newRole,
  });

  /// 관리자 위임 — [fromUid]를 [previousAdminRole]로, [toUid]를 관리자로 한 번에 바꾼다
  /// - 트랜잭션에서 [fromUid]가 아직 관리자인지(`StorePermissionDeniedException`),
  ///   [toUid]가 아직 스태프·뷰어인지(`StoreDelegationTargetInvalidException`) 확인한다
  Future<Either<Exception, void>> delegateAdmin({
    required String storeId,
    required String fromUid,
    required String toUid,
    required UserRole previousAdminRole,
  });
}
