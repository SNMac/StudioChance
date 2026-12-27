import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_caption.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/stats/utils/stats_formatter.dart';
import 'package:studio_chance/presentation/stats/widgets/rolling_number_text.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_row.dart';

/// 예약 현황 — 확정·입금 대기·취소의 건수와 금액
class StatsStatusCard extends StatelessWidget {
  const StatsStatusCard({super.key, required this.stats});

  final ReservationStats stats;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final valueStyle = textTheme.bodyLarge?.copyWith(
      fontWeight: FontWeight.normal,
    );

    return GroupedFormContainer(
      header: GroupedFormCaption.header(
        stats.isPartlyAdmin ? '예약 현황 · 금액은 관리자인 점포만' : '예약 현황',
      ),
      children: [
        for (final (title, tally) in [
          ('확정', stats.confirmed),
          ('입금 대기', stats.pending),
          ('취소', stats.canceled),
        ])
          StatsRow(
            children: [
              Text(title, style: textTheme.bodyLarge),
              if (tally.amount != null)
                RollingNumberText(
                  tally.countText,
                  style: textTheme.labelLarge?.copyWith(
                    color: context.secondaryLabel,
                  ),
                ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: RollingNumberText(
                    tally.primaryText,
                    style: valueStyle,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
