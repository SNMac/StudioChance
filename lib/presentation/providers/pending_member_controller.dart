import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/action_runner.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';

part 'pending_member_controller.g.dart';

/// 승인 대기 멤버의 승인·거절 액션을 UseCase에 위임한다.
///
/// 위젯이 `*_use_case_provider.dart`를 직접 읽지 않도록 하기 위한 계층이다.
/// (CLAUDE.md "Presentation → Domain 접근 규칙")
@riverpod
class PendingMemberController extends _$PendingMemberController
    with ActionRunner {
  @override
  FutureOr<void> build() {}

  /// 신청자를 승인한다. 역할은 신청 시 선택한 값을 그대로 사용한다.
  Future<bool> approve({
    required String storeId,
    required String uid,
    required UserRole role,
  }) {
    return _run(
      '멤버 승인',
      storeId,
      () => ref
          .read(storeUseCaseProvider)
          .approveMember(storeId: storeId, targetUid: uid, role: role),
    );
  }

  /// 신청을 거절한다 (대기 명단 및 대상 사용자의 점포 정보에서 제거).
  Future<bool> reject({required String storeId, required String uid}) {
    return _run(
      '가입 신청 거절',
      storeId,
      () => ref
          .read(storeUseCaseProvider)
          .removeMember(storeId: storeId, targetUid: uid),
    );
  }

  Future<bool> _run(
    String label,
    String storeId,
    Future<Either<Exception, void>> Function() action,
  ) {
    return runAction(
      label,
      action,
      onSuccess: () => ref.invalidate(storeDetailProvider(storeId)),
      onFailure: (e) {
        // 화면의 명단이 낡았을 때도 거부된다 (이미 나가거나 신청을 취소한 사람)
        if (e is StorePermissionDeniedException) {
          ref.invalidate(storeDetailProvider(storeId));
        }
      },
    );
  }
}
