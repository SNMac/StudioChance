import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

part 'stats_store_filter_controller.g.dart';

/// 예약 통계에서 뺀 점포 ID 집합.
///
/// 탭을 떠나도 유지하지만, 홈 필터와 달리 저장하지 않아 앱을 새로 켜거나 계정을 바꾸면
/// 전체 점포로 시작한다. 전에 해제한 점포가 빠진 채 매출이 적게 보이는 것을 막기 위해서다.
///
/// 고른 점포가 아니라 뺀 점포를 가진다. 사용자 정보가 갱신돼도(멤버 구성 변화 알림 등)
/// 같은 계정이면 다시 만들어지지 않아 해제한 점포가 그대로 빠져 있다.
@Riverpod(keepAlive: true)
class StatsStoreFilterController extends _$StatsStoreFilterController {
  @override
  Set<String> build() {
    ref.watch(currentUserProvider.select((u) => u.value?.id));
    return const {};
  }

  void toggle(String storeId) => state = state.contains(storeId)
      ? state.difference({storeId})
      : {...state, storeId};

  /// 전체 선택 상태이면 전체 해제, 아니면 전체 선택
  void toggleAll() {
    final allIds = ref.read(_memberStoreIdsProvider);
    state = state.any(allIds.contains) ? const {} : allIds.toSet();
  }
}

/// 예약 통계에 넣을 점포 ID 집합
@Riverpod(keepAlive: true)
Set<String> statsSelectedStoreIds(Ref ref) => ref
    .watch(_memberStoreIdsProvider)
    .toSet()
    .difference(ref.watch(statsStoreFilterControllerProvider));

/// 예약 통계에서 뺀 점포가 있는지
@riverpod
bool isStatsStoreFiltered(Ref ref) =>
    ref.watch(statsSelectedStoreIdsProvider).length <
    ref.watch(_memberStoreIdsProvider).length;

@Riverpod(keepAlive: true)
List<String> _memberStoreIds(Ref ref) => [
  for (final info
      in ref.watch(
            currentUserProvider.select((u) => u.value?.memberStoreInfos),
          ) ??
          const [])
    info.id,
];
