import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/domain/entities/stats_period.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';
import 'package:studio_chance/domain/use_cases/reservation_stats_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/stats_period_controller.dart';
import 'package:studio_chance/presentation/providers/stats_store_filter_controller.dart';

part 'reservation_stats_provider.g.dart';

/// 실패하면 화면의 '다시 시도'로만 다시 부른다. 기본 자동 재시도는 실패 화면 뒤에서
/// 점포마다 여러 쿼리를 되풀이한다
Duration? _noRetry(int retryCount, Object error) => null;

/// 예약 통계와 그것을 구한 조건.
///
/// 조건을 바꾸거나 탭에 다시 들어와 새로 불러오는 동안 이전 통계를 보여준다. 화면은 지금
/// 고른 조건이 아니라 여기 담긴 조건을 써야 제목과 숫자의 기간이 어긋나지 않고, 계정을
/// 바꿨을 때 이전 계정의 통계를 걸러낼 수 있다
typedef LoadedReservationStats = ({
  String? userId,
  StatsPeriod period,
  Set<String> storeIds,
  ReservationStats stats,
});

/// 고른 기간과 점포의 예약 통계. 탭을 떠나도 버리지 않으며, 화면이 떠날 때 무효화해 다시
/// 들어올 때 새로 불러온다
@Riverpod(keepAlive: true, retry: _noRetry)
Future<LoadedReservationStats> reservationStats(Ref ref) async {
  final useCase = ref.watch(reservationStatsUseCaseProvider);
  final period = ref.watch(statsPeriodControllerProvider);
  final selectedIds = ref.watch(statsSelectedStoreIdsProvider);
  final user = await ref.watch(currentUserProvider.future);

  final result = await useCase.getStats(
    period: period,
    stores: [
      for (final info in user?.memberStoreInfos ?? const <UserStoreInfo>[])
        if (selectedIds.contains(info.id)) info,
    ],
    now: DateTime.now(),
  );
  return result.fold(
    (error) => throw error,
    (stats) =>
        (userId: user?.id, period: period, storeIds: selectedIds, stats: stats),
  );
}
