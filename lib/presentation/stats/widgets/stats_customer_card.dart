import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/phone_formatter.dart';
import 'package:studio_chance/presentation/commons/extensions/price_formatter.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_caption.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_row.dart';

/// 고객 방문 횟수 상위 고객
class StatsCustomerCard extends StatelessWidget {
  const StatsCustomerCard({super.key, required this.stats});

  final ReservationStats stats;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final valueStyle = textTheme.bodyLarge?.copyWith(
      fontWeight: FontWeight.normal,
    );

    return GroupedFormContainer(
      header: const GroupedFormCaption.header(
        '고객 방문 횟수 · 상위 ${ReservationStats.topCustomerCount}명',
      ),
      children: [
        for (final (index, customer) in stats.topCustomers.indexed)
          StatsRow(
            children: [
              SizedBox(
                width: MediaQuery.textScalerOf(context).scale(16),
                child: Text(
                  '${index + 1}',
                  style: valueStyle?.copyWith(color: context.secondaryLabel),
                ),
              ),
              Expanded(
                // 좁은 기기에서 글자 배율이 크면 전화번호를 다음 줄로 내린다
                child: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      customer.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge,
                    ),
                    Text(
                      customer.phone.maskedPhone,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge?.copyWith(
                        color: context.secondaryLabel,
                      ),
                    ),
                  ],
                ),
              ),
              Text('${customer.count.formattedAmount}회', style: valueStyle),
            ],
          ),
      ],
    );
  }
}
