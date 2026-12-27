import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/price_formatter.dart';
import 'package:studio_chance/presentation/commons/extensions/store_color_extensions.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_caption.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/commons/widgets/store_color_dot.dart';
import 'package:studio_chance/presentation/stats/widgets/rolling_number_text.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_motion.dart';

/// 색 점(8)과 간격(8)만큼 들여써 점포명과 왼쪽을 맞춘다
const double _contentIndent = 16;

/// 점포별 매출과 방문자. 매출을 볼 수 없는 점포는 방문자만, 볼 수 있는 점포가 하나도
/// 없으면 방문자끼리 비교한다
class StatsStoreCard extends StatelessWidget {
  const StatsStoreCard({super.key, required this.stats});

  final ReservationStats stats;

  @override
  Widget build(BuildContext context) {
    final comparesRevenue = stats.canSeeAmount;
    final total = stats.stores.fold(
      0,
      (sum, s) => sum + (comparesRevenue ? s.revenue ?? 0 : s.visitors),
    );

    return GroupedFormContainer(
      header: GroupedFormCaption.header(comparesRevenue ? '점포별 비교' : '점포별 방문자'),
      children: [
        for (final store in stats.stores)
          // 점포를 빼거나 넣어도 남은 점포는 자기 값에서 이어서 움직이게 한다
          _StoreRow(
            key: ValueKey(store.store.id),
            storeStats: store,
            comparesRevenue: comparesRevenue,
            total: total,
          ),
      ],
    );
  }
}

class _StoreRow extends StatelessWidget {
  const _StoreRow({
    super.key,
    required this.storeStats,
    required this.comparesRevenue,
    required this.total,
  });

  final StoreStats storeStats;
  final bool comparesRevenue;
  final int total;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final StoreStats(:store, :revenue, :visitors) = storeStats;
    final visitorsText = '${visitors.formattedAmount}명';
    // 막대로 비교할 값. 매출을 비교하는데 이 점포의 매출을 볼 수 없으면 null이다
    final compared = comparesRevenue ? revenue : visitors;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: horizontalPadding,
        vertical: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => Row(
              spacing: 8,
              children: [
                StoreColorDot(color: store.color),
                Expanded(
                  child: Text(
                    store.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyLarge?.copyWith(height: 1.2),
                  ),
                ),
                if (compared != null)
                  // 금액이 길어도 점포명이 사라지지 않도록 폭을 제한하고 줄여서 담는다
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * 0.6,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: RollingNumberText(
                        comparesRevenue
                            ? compared.formattedPrice
                            : visitorsText,
                        style: textTheme.bodyLarge?.copyWith(
                          height: 1.2,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (compared != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: _contentIndent),
              child: Container(
                height: 6,
                color: context.tertiarySystemFill,
                alignment: AlignmentDirectional.centerStart,
                child: AnimatedStatsBars<String>(
                  lengths: {
                    store.id: total <= 0
                        ? 0
                        : (compared / total).clamp(0, 1).toDouble(),
                  },
                  builder: (context, lengths) => FractionallySizedBox(
                    widthFactor: lengths[store.id] ?? 0,
                    child: Container(
                      color: Color(store.color.foregroundColorValue),
                    ),
                  ),
                ),
              ),
            ),
          if (comparesRevenue)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: _contentIndent),
              child: RollingNumberText(
                '방문자 $visitorsText',
                style: textTheme.labelMedium?.copyWith(
                  height: 1.2,
                  color: context.secondaryLabel,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
