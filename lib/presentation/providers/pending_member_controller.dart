import 'dart:async';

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
///
/// 신청자마다 따로 두어 여러 신청을 동시에 처리한다. 같은 신청의 중복 처리만 막는다.
@riverpod
class PendingMemberController extends _$PendingMemberController
    with ActionRunner {
  @override
  FutureOr<void> build(String storeId, String uid) {
    listenSelf((_, next) {
      next.whenOrNull(
        error: (e, stackTrace) => ref
            .read(pendingMemberFailureProvider.notifier)
            .report(e, stackTrace),
      );
    });
  }

  /// 신청자를 승인한다. 역할은 신청 시 선택한 값을 그대로 사용한다.
  Future<bool> approve({required UserRole role}) {
    return _run(
      '멤버 승인',
      () => ref
          .read(storeUseCaseProvider)
          .approveMember(storeId: storeId, targetUid: uid, role: role),
    );
  }

  /// 신청을 거절한다 (대기 명단 및 대상 사용자의 점포 정보에서 제거).
  Future<bool> reject() {
    return _run(
      '가입 신청 거절',
      () => ref
          .read(storeUseCaseProvider)
          .removeMember(storeId: storeId, targetUid: uid),
    );
  }

  Future<bool> _run(
    String label,
    Future<Either<Exception, void>> Function() action,
  ) {
    return runAction(
      label,
      () =>
          TaskEither(action)
              .flatMap((_) => TaskEither.fromTask(Task(_reloadStore)))
              .run(),
      onFailure: (e) {
        // 화면의 명단이 낡았을 때도 거부된다 (이미 나가거나 신청을 취소한 사람)
        if (e is StorePermissionDeniedException) {
          ref.invalidate(storeDetailProvider(storeId));
        }
      },
    );
  }

  /// 명단을 다시 읽는다. 읽는 동안도 처리 중으로 두어, 이미 처리한 신청의 버튼이
  /// 행이 사라지기 전에 다시 나타나지 않게 한다.
  ///
  /// 읽지 못해도 승인·거절은 이미 끝났으므로 실패로 보지 않는다. 자동 재시도가 끝날 때까지(수십 초)
  /// 기다리지 않도록 `.future` 대신 상태를 본다
  Future<void> _reloadStore() async {
    final provider = storeDetailProvider(storeId);
    ref.invalidate(provider);

    final reloaded = Completer<void>();
    // 구독하는 동안에는 화면이 모두 닫혀도 읽기가 정리되지 않는다
    final subscription = ref.listen(provider, (previous, store) {
      // 다시 읽는 동안에는 이전 오류가 그대로 남아 있다
      final hasFailed =
          previous != null &&
          store.hasError &&
          !identical(store.error, previous.error);
      if (store.isLoading && !hasFailed) return;
      if (!reloaded.isCompleted) reloaded.complete();
    }, fireImmediately: true);
    try {
      await reloaded.future;
    } finally {
      subscription.close();
    }
  }
}

/// 승인·거절의 마지막 실패.
///
/// [PendingMemberController]가 신청자마다 따로 있어 화면이 한꺼번에 들을 수 없으므로,
/// 실패를 여기로 모아 `MyPageScreen`이 알린다.
@riverpod
class PendingMemberFailure extends _$PendingMemberFailure {
  @override
  FutureOr<void> build() {}

  void report(Object error, StackTrace stackTrace) {
    state = AsyncError(error, stackTrace);
  }
}
