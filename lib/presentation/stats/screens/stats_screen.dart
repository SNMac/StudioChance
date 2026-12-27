import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/string_extension.dart';
import 'package:studio_chance/presentation/commons/widgets/app_toast.dart';
import 'package:studio_chance/presentation/home/widgets/home_tab_bar.dart';
import 'package:studio_chance/presentation/providers/reservation_stats_provider.dart';
import 'package:studio_chance/presentation/providers/stats_period_controller.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_customer_card.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_nav_bar.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_platform_card.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_revenue_section.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_status_card.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_store_card.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_totals_card.dart';

/// 예약 통계. 금액은 관리자인 점포만 보여준다 — 화면 표시만 나누는 것이고 Firestore
/// Rules는 멤버 모두에게 예약 읽기를 허용한다
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(reservationStatsProvider);

    // 오프라인이면 탭에 들어왔을 때 한 번만 알린다. 이전 값도 저장된 예약으로 계산한
    // 것이면 이미 알렸으므로, 오프라인에서 기간이나 점포를 바꿔도 다시 알리지 않는다
    ref.listen(reservationStatsProvider, (previous, next) {
      if (next.isLoading || next.hasError) return;
      final wasFromCache = previous?.value?.isFromCache ?? false;
      if (wasFromCache || !(next.value?.isFromCache ?? false)) return;
      showAppToast(context, '인터넷에 연결할 수 없어 기기에 저장된 예약으로 계산했습니다.'.insertZwj());
    });

    return Scaffold(
      backgroundColor: context.systemGroupedBackground,
      bottomNavigationBar: const HomeTabBar(),
      body: SafeArea(
        child: Column(
          children: [
            const StatsNavBar(),
            Expanded(
              child: switch (stats) {
                // 기간이나 점포를 바꾸면 이전 값을 들고 다시 불러온다. 제목과 숫자의 기간이
                // 어긋나 보이지 않도록 이전 값 대신 불러오는 중을 보여준다
                AsyncValue(isLoading: true) => const Center(
                  child: CircularProgressIndicator.adaptive(),
                ),
                AsyncValue(hasError: true) => _LoadFailure(
                  onRetry: () => ref.invalidate(reservationStatsProvider),
                ),
                AsyncValue(:final value?) when value.stores.isEmpty => Center(
                  child: Text(
                    '선택한 점포가 없습니다',
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: context.secondaryLabel),
                  ),
                ),
                AsyncValue(:final value?) => _StatsContent(stats: value),
                _ => const SizedBox.shrink(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsContent extends ConsumerWidget {
  const _StatsContent({required this.stats});

  final ReservationStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(statsPeriodControllerProvider);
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
              style: textTheme.bodyLarge?.copyWith(color: context.systemBlue),
            ),
          ),
        ],
      ),
    );
  }
}
