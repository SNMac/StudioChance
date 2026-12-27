import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/domain/entities/stats_period.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/stats/utils/stats_formatter.dart';
import 'package:studio_chance/presentation/stats/widgets/rolling_number_text.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_bar_chart.dart';

/// 고른 기간의 매출(금액을 볼 수 없으면 예약 건수)과 지난 기간 비교, 막대그래프
class StatsRevenueSection extends StatelessWidget {
  const StatsRevenueSection({
    super.key,
    required this.stats,
    required this.period,
    required this.now,
  });

  final ReservationStats stats;
  final StatsPeriod period;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final captionStyle = textTheme.labelLarge?.copyWith(
      height: 1.2,
      color: context.secondaryLabel,
    );
    final previous = stats.previousConfirmed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              '${period.title} ${stats.canSeeAmount ? '매출' : '예약'}',
              style: captionStyle,
            ),
            // 큰 금액과 글자 배율이 겹치면 한 줄에 들어가지 않으므로 줄여서 담는다
            FittedBox(
              fit: BoxFit.scaleDown,
              child: RollingNumberText(
                stats.confirmed.primaryText,
                style: textTheme.headlineLarge?.copyWith(
                  fontSize: 34,
                  height: 1.2,
                ),
              ),
            ),
            if (stats.isPartlyAdmin)
              Text(
                '관리자인 점포 ${stats.adminStoreCount}곳의 매출',
                style: captionStyle,
              ),
            if (previous != null && !stats.isEmpty)
              RollingNumberText(
                '${period.previousTitle} ${previous.primaryText}',
                style: captionStyle,
              ),
          ],
        ),
        Stack(
          alignment: Alignment.center,
          children: [
            // 단위가 바뀌면 막대의 뜻이 달라지므로 이어서 움직이지 않고 0에서 새로 그린다
            StatsBarChart(
              key: ValueKey(period.unit),
              bars: stats.bars,
              period: period,
              now: now,
            ),
            if (stats.isEmpty)
              // 저장된 예약이 없는 것이지 예약이 없다고 단정할 수는 없다
              Text(
                stats.isFromCache ? '기기에 저장된 예약이 없습니다' : '이 기간에 예약이 없습니다',
                style: captionStyle,
              ),
          ],
        ),
      ],
    );
  }
}
