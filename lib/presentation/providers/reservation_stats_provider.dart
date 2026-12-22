import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';
import 'package:studio_chance/domain/use_cases/reservation_stats_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/stats_period_controller.dart';
import 'package:studio_chance/presentation/providers/stats_store_filter_controller.dart';

part 'reservation_stats_provider.g.dart';

/// 실패하면 화면의 '다시 시도'로만 다시 부른다. 기본 자동 재시도는 실패 화면 뒤에서
/// 점포마다 여러 쿼리를 되풀이한다
Duration? _noRetry(int retryCount, Object error) => null;

/// 고른 기간과 점포의 예약 통계
@Riverpod(retry: _noRetry)
Future<ReservationStats> reservationStats(Ref ref) async {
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
  return result.fold((error) => throw error, (stats) => stats);
}
