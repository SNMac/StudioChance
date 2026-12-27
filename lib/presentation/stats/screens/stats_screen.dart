import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/domain/entities/stats_period.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/widgets/app_toast.dart';
import 'package:studio_chance/presentation/commons/widgets/tab_stack.dart';
import 'package:studio_chance/presentation/home/widgets/home_tab_bar.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/reservation_stats_provider.dart';
import 'package:studio_chance/presentation/providers/stats_period_controller.dart';
import 'package:studio_chance/presentation/providers/stats_store_filter_controller.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_customer_card.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_motion.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_nav_bar.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_platform_card.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_revenue_section.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_status_card.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_store_card.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_totals_card.dart';

/// 예약 통계. 금액은 관리자인 점포만 보여준다 — 화면 표시만 나누는 것이고 Firestore
/// Rules는 멤버 모두에게 예약 읽기를 허용한다
class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> with TabLeaveMixin {
  /// 탭에 들어온 뒤 마지막으로 받은 통계가 기기에 저장된 예약으로 계산한 것인지
  bool _wasFromCache = false;

  /// 탭을 떠나도 통계를 버리지 않는다. 다시 들어오면 이전 통계를 보여주면서 새로 불러온다
  @override
  void onTabLeft() {
    _wasFromCache = false;
    ref.invalidate(reservationStatsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(currentUserProvider.select((u) => u.value?.id));
    final period = ref.watch(statsPeriodControllerProvider);
    final storeIds = ref.watch(statsSelectedStoreIdsProvider);

    /// 보여줄 통계. 없으면 null이다
    LoadedReservationStats? visibleOf(
      AsyncValue<LoadedReservationStats> result,
    ) {
      final loaded = result.value;
      // 계정을 바꾸고 새로 불러오는 동안에는 이전 계정의 통계가 남아 있다
      if (loaded == null || loaded.userId != userId) return null;
      // 새로 불러오지 못해도 지금 고른 조건의 통계면 계속 보여준다. 기간이나 점포를 바꾸다
      // 실패했으면 다른 조건의 숫자가 남지 않도록 실패를 알린다
      final isCurrent =
          loaded.period == period && setEquals(loaded.storeIds, storeIds);
      return result.hasError && !isCurrent ? null : loaded;
    }

    // 다른 탭을 보는 동안에는 듣지 않는다. 들으면 점포나 예약이 바뀔 때마다 뒤에서 다시
    // 조회하고, 다른 탭 위에 안내를 띄운다
    if (TabScope.isActiveOf(context)) {
      ref.listen(reservationStatsProvider, (_, next) {
        if (next.isLoading) return;
        if (next.hasError) {
          // 이전 통계가 그대로 남아 최신으로 보이므로 알린다. 남은 통계가 없으면 화면이 알린다
          if (visibleOf(next) != null) {
            showAppToast(context, '최신 통계를 불러오지 못해 이전 통계를 보여줍니다.');
          }
          return;
        }
        // 오프라인이면 탭에 들어왔을 때 한 번만 알린다. 이미 알렸으므로 오프라인에서 기간이나
        // 점포를 바꿔도 다시 알리지 않는다
        final isFromCache = next.value?.stats.isFromCache ?? false;
        if (isFromCache && !_wasFromCache) {
          showAppToast(context, '인터넷에 연결할 수 없어 기기에 저장된 예약으로 계산했습니다.');
        }
        _wasFromCache = isFromCache;
      });
    }

    final result = ref.watch(reservationStatsProvider);
    final loaded = visibleOf(result);
    final hasStores = loaded != null && loaded.stats.stores.isNotEmpty;

    return Scaffold(
      backgroundColor: context.systemGroupedBackground,
      bottomNavigationBar: const HomeTabBar(),
      body: SafeArea(
        child: Column(
          children: [
            const StatsNavBar(),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // 새로 불러오는 동안에도 이전 통계를 그대로 보여준다
                  if (hasStores)
                    StatsMotion(
                      context: context,
                      animatesEntrance: !result.isLoading,
                      child: _StatsContent(
                        stats: loaded.stats,
                        period: loaded.period,
                      ),
                    )
                  else if (!result.isLoading)
                    if (loaded != null)
                      Center(
                        child: Text(
                          '선택한 점포가 없습니다',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(color: context.secondaryLabel),
                        ),
                      )
                    else if (result.hasError)
                      _LoadFailure(
                        onRetry: () => ref.invalidate(reservationStatsProvider),
                      ),
                  if (result.isLoading)
                    const IgnorePointer(
                      child: Center(
                        child: CircularProgressIndicator.adaptive(),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsContent extends StatelessWidget {
  const _StatsContent({required this.stats, required this.period});

  final ReservationStats stats;

  /// [stats]를 구한 기간. 새로 불러오는 동안에는 지금 고른 기간과 다르다
  final StatsPeriod period;

  @override
  Widget build(BuildContext context) {
    final hasConfirmed = stats.confirmed.count > 0;

    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        horizontalPadding,
        16,
        horizontalPadding,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 24,
        children: [
          StatsRevenueSection(
            stats: stats,
            period: period,
            now: DateTime.now(),
          ),
          StatsTotalsCard(stats: stats),
          if (!stats.isEmpty) StatsStatusCard(stats: stats),
          if (hasConfirmed) StatsPlatformCard(stats: stats),
          if (stats.topCustomers.isNotEmpty) StatsCustomerCard(stats: stats),
          if (!stats.isEmpty && stats.stores.length > 1)
            StatsStoreCard(stats: stats),
        ],
      ),
    );
  }
}

class _LoadFailure extends StatelessWidget {
  const _LoadFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Text('통계를 불러오지 못했습니다', style: textTheme.bodyLarge),
          Text(
            '잠시 후 다시 시도해 주세요.',
            style: textTheme.labelLarge?.copyWith(
              color: context.secondaryLabel,
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: horizontalPadding,
            ),
            onPressed: onRetry,
            child: Text(
              '다시 시도',
              style: textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
