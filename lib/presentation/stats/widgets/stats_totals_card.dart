import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/text_style_extension.dart';
import 'package:studio_chance/presentation/stats/utils/stats_formatter.dart';
import 'package:studio_chance/presentation/stats/widgets/rolling_number_text.dart';

const double _cellPadding = 6;
const double _dividerWidth = 0.5;

/// 오늘·이번 달·올해. 고른 기간과 무관하게 늘 같은 값이다
class StatsTotalsCard extends StatelessWidget {
  const StatsTotalsCard({super.key, required this.stats});

  final ReservationStats stats;

  @override
  Widget build(BuildContext context) {
    final cells = [
      ('오늘', stats.today),
      ('이번 달', stats.thisMonth),
      ('올해', stats.thisYear),
    ].map((e) => (title: e.$1, value: e.$2?.primaryText ?? '-')).toList();

    final textTheme = Theme.of(context).textTheme;
    // RollingNumberText가 그리는 폭과 _fittedFontSize가 재는 폭을 같게 한다
    final valueStyle = textTheme.titleSmall!
        .copyWith(height: 1.2)
        .tabularFigures;

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: context.secondarySystemGroupedBackground,
        borderRadius: BorderRadius.circular(formBorderRadius),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cellWidth = (constraints.maxWidth - _dividerWidth * 2) / 3;
          final fontSize = _fittedFontSize(
            context,
            texts: [for (final cell in cells) cell.value],
            style: valueStyle,
            maxWidth: cellWidth - _cellPadding * 2,
          );
          return Row(
            children: [
              for (final (index, cell) in cells.indexed) ...[
                if (index > 0)
                  Container(
                    width: _dividerWidth,
                    height: 40,
                    color: context.separator,
                  ),
                Expanded(
                  child: Column(
                    spacing: 6,
                    children: [
                      Text(
                        cell.title,
                        style: textTheme.labelMedium?.copyWith(
                          height: 1.2,
                          color: context.secondaryLabel,
                        ),
                      ),
                      // 배율은 fontSize에 이미 들어 있다
                      RollingNumberText(
                        cell.value,
                        textScaler: TextScaler.noScaling,
                        style: valueStyle.copyWith(fontSize: fontSize),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  /// [texts]가 모두 [maxWidth] 안에 들어가는 글자 크기 (글자 배율 적용 후 크기).
  ///
  /// 칸마다 따로 줄이면 세 금액의 크기가 달라 보이므로 가장 긴 것에 맞춰 함께 줄인다
  double _fittedFontSize(
    BuildContext context, {
    required List<String> texts,
    required TextStyle style,
    required double maxWidth,
  }) {
    final scaled = MediaQuery.textScalerOf(context).scale(style.fontSize!);
    final widest = texts
        .map((text) {
          final painter = TextPainter(
            text: TextSpan(
              text: text,
              style: DefaultTextStyle.of(context).style
                  .merge(style)
                  .copyWith(fontSize: scaled),
            ),
            textDirection: Directionality.of(context),
            maxLines: 1,
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width;
        })
        .reduce(max);
    return widest <= maxWidth ? scaled : scaled * maxWidth / widest;
  }
}
