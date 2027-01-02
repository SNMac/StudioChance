import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/domain/entities/user_store_info.dart';
import 'package:studio_chance/domain/use_cases/user_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/account_deletion_controller.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';

part 'membership_sync_controller.g.dart';

/// 구독이 끊겼을 때 다시 지켜보기까지 기다리는 시간
const _resubscribeDelay = Duration(seconds: 30);

/// 다른 사람이 바꾼 내 점포(가입 승인·거절, 역할 변경, 추방, 점포 삭제 등)를 바로 반영한다.
/// `MyApp`이 앱 생명주기 동안 유지한다
///
/// 사용자 정보와 점포 상세는 한 번 읽고 나면 스스로 갱신되지 않는다. 알림을 받아도 다시 읽지만
/// (`NotificationController`) 스태프와 뷰어 사이의 역할 변경에는 알림이 없고, 알림을 꺼 두었거나
/// 누르지 않고 앱을 열면 알 수 없다. 이 변경들은 모두 내 점포 항목(ADR-0009)을 함께 고치므로
/// 점포 항목만 지켜본다.
@Riverpod(keepAlive: true)
class MembershipSyncController extends _$MembershipSyncController {
  final _logger = Logger();

  @override
  void build() {
    // 가입 중에는 지켜보지 않는다. 이 기기에서 한 점포 생성·가입 신청으로 사용자 정보를 먼저 다시
    // 읽으면 라우터가 안내 창을 건너뛰고 홈으로 보낸다
    // (`InviteCodeVerificationController.completeJoin`)
    final uid = ref.watch(
      currentUserProvider.select((state) {
        final user = state.value;
        return user == null || user.isNewUser ? null : user.id;
      }),
    );
    if (uid == null) return;

    List<UserStoreInfo>? lastReceived;
    Timer? resubscribeTimer;
    final subscription = ref
        .watch(userUseCaseProvider)
        .watchStoreInfos(uid)
        .listen(
          (storeInfos) {
            // 계정을 삭제하면서 점포를 정리하는 중이다. 이때 사용자 정보를 다시 읽으면 삭제 중인
            // 계정을 읽게 된다. 삭제가 중간에 실패하면 다음에 온 것과 비교해 반영하도록 기억하지 않는다
            if (ref.read(accountDeletionControllerProvider).isLoading) return;

            // 처음 온 것은 이미 읽은 사용자 정보와 비교한다. 보통은 같지만, 오프라인으로 앱을 켰거나
            // 구독이 끊겼던 동안 바뀌었으면 다르다
            final before =
                lastReceived ??
                ref.read(currentUserProvider).value?.storeInfos ??
                const [];
            lastReceived = storeInfos;
            _refresh(_changedStoreIds(before, storeInfos));
          },
          // 오류가 나면 Firestore는 더 보내지 않으므로 다시 구독한다. 로그아웃하면서 난 권한 오류라면
          // 기다리는 사이 uid가 바뀌어 타이머가 취소된다
          onError: (Object e) {
            _logger.w('내 점포를 지켜보지 못해 다시 시도함', error: e);
            resubscribeTimer?.cancel();
            resubscribeTimer = Timer(_resubscribeDelay, ref.invalidateSelf);
          },
        );
    ref.onDispose(() {
      resubscribeTimer?.cancel();
      subscription.cancel();
    });
  }

  /// 이 기기에서 바꾼 것이면 이미 다시 읽었더라도 한 번 더 읽는다. 구독 중인 Firestore는 서버의
  /// 변경을 받기 전까지 이전 점포 항목을 돌려줄 수 있어, 먼저 읽은 것이 낡았을 수 있다
  void _refresh(Set<String> changedStoreIds) {
    if (changedStoreIds.isEmpty) return;

    ref.invalidate(currentUserProvider);
    for (final storeId in changedStoreIds) {
      ref.invalidate(storeDetailProvider(storeId));
    }
  }
}

/// 새로 생기거나 바뀌거나 사라진 점포
Set<String> _changedStoreIds(
  List<UserStoreInfo> before,
  List<UserStoreInfo> after,
) {
  final beforeById = {for (final info in before) info.id: info};
  final afterById = {for (final info in after) info.id: info};
  return {
    ...beforeById.keys,
    ...afterById.keys,
  }.where((id) => beforeById[id] != afterById[id]).toSet();
}
