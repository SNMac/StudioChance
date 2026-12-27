import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/enums/stats_period_unit.dart';
import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/domain/entities/stats_period.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/stats/utils/stats_formatter.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_motion.dart';

const double _plotHeight = 128;

/// 가장 높은 막대의 높이. 남는 위쪽은 값 라벨 자리다
const double _maxBarHeight = 110;
const double _maxY = _plotHeight / _maxBarHeight;
const double _maxBarWidth = 24;
const double _axisLabelHeight = 18;

/// 기간 단위마다 막대 하나로 매출(금액을 볼 수 없으면 예약 건수)을 보여주는 그래프.
///
/// 막대 위에는 짧은 값을 보여준다 — 일은 최고 막대, 월은 최고 막대와 이번 달 막대, 년은
/// 모든 막대이며 서로 겹치는 라벨은 뺀다. 막대를 누르면 그 막대의 정확한 값만 말풍선으로
/// 보여준다.
class StatsBarChart extends StatefulWidget {
  const StatsBarChart({
    super.key,
    required this.bars,
    required this.period,
    required this.now,
  });

  final List<StatsBar> bars;
  final StatsPeriod period;
  final DateTime now;

  @override
  State<StatsBarChart> createState() => _StatsBarChartState();
}

class _StatsBarChartState extends State<StatsBarChart> {
  int? _touchedIndex;

  @override
  void didUpdateWidget(StatsBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 같은 자리에 다른 막대가 올 수 있다
    if (!listEquals(oldWidget.bars, widget.bars)) _touchedIndex = null;
  }

  /// 같은 단위의 다른 기간과 짝지을 막대의 번호. 예: 9월 5일과 10월 5일은 모두 5
  int _slotOf(StatsBar bar) => switch (widget.period.unit) {
    StatsPeriodUnit.day => bar.start.day,
    StatsPeriodUnit.month => bar.start.month,
    StatsPeriodUnit.year => bar.start.year,
  };

  double _valueOf(StatsBar bar) =>
      max(0, bar.confirmed.amount ?? bar.confirmed.count).toDouble();

  void _onTouch(FlTouchEvent event, BarTouchResponse? response) {
    if (event is! FlTapUpEvent) return;
    final index = response?.spot?.touchedBarGroupIndex;
    setState(() => _touchedIndex = index == _touchedIndex ? null : index);
  }

  @override
  Widget build(BuildContext context) {
    final bars = widget.bars;
    final values = [for (final bar in bars) _valueOf(bar)];
    final maxValue = values.reduce(max);
    final currentStart = widget.period.barStartOf(widget.now);
    final barColor = Theme.of(context).colorScheme.primary;

    final labelStyle = Theme.of(context).textTheme.labelSmall!.copyWith(
      height: 1.2,
      fontWeight: FontWeight.w700,
      color: context.label,
    );
    final axisHeight = MediaQuery.textScalerOf(context).scale(_axisLabelHeight);

    return SizedBox(
      height: _plotHeight + axisHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final barWidth = min(
            _maxBarWidth,
            constraints.maxWidth / bars.length * 0.6,
          );
          final labeledIndexes = _labeledIndexes(
            values: values,
            maxValue: maxValue,
            currentStart: currentStart,
            chartWidth: constraints.maxWidth,
            labelStyle: labelStyle,
          );
          return AnimatedStatsBars<int>(
            // 가장 높은 막대를 1로 본 길이
            lengths: {
              for (final (index, bar) in bars.indexed)
                _slotOf(bar): maxValue == 0 ? 0 : values[index] / maxValue,
            },
            builder: (context, lengths) => BarChart(
              // 내장 애니메이션은 막대를 순서로만 짝지어, 늘어난 막대가 갑자기 나타나고 년
              // 단위에서는 다른 해의 막대끼리 이어진다. 움직임은 AnimatedStatsBars가 맡는다
              duration: Duration.zero,
              BarChartData(
                maxY: _maxY,
                alignment: BarChartAlignment.spaceAround,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(
                  border: Border(bottom: BorderSide(color: context.separator)),
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(),
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: axisHeight,
                      getTitlesWidget: (value, meta) => SideTitleWidget(
                        meta: meta,
                        space: 4,
                        child: Text(
                          _axisLabelOf(value.toInt()),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                height: 1.2,
                                color: context.secondaryLabel,
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  handleBuiltInTouches: false,
                  // 낮은 막대도 누르기 쉽게 막대 위 빈 곳까지 누를 수 있게 한다
                  allowTouchBarBackDraw: true,
                  touchCallback: _onTouch,
                  touchTooltipData: _tooltipData(context, labelStyle),
                ),
                barGroups: [
                  for (final (index, bar) in bars.indexed)
                    BarChartGroupData(
                      x: index,
                      showingTooltipIndicators: labeledIndexes.contains(index)
                          ? const [0]
                          : const [],
                      barRods: [
                        BarChartRodData(
                          toY: lengths[_slotOf(bar)] ?? 0,
                          width: barWidth,
                          color: bar.start == currentStart
                              ? barColor
                              : barColor.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(min(4, barWidth / 3)),
                          ),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: _maxY,
                            color: Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// 값을 보여줄 막대. 누른 막대가 있으면 그것만 보여준다.
  ///
  /// 최고 막대를 먼저 넣고, 이미 넣은 라벨과 겹치는 막대는 뺀다
  Set<int> _labeledIndexes({
    required List<double> values,
    required double maxValue,
    required DateTime currentStart,
    required double chartWidth,
    required TextStyle labelStyle,
  }) {
    if (_touchedIndex case final index?) return {index};
    if (maxValue == 0) return const {};

    final unit = widget.period.unit;
    final candidates = {
      values.indexOf(maxValue),
      for (final (index, value) in values.indexed)
        if (value > 0 &&
            (unit == StatsPeriodUnit.year ||
                unit == StatsPeriodUnit.month &&
                    widget.bars[index].start == currentStart))
          index,
    };

    final placed = <int, Rect>{};
    for (final index in candidates) {
      final size = _labelSizeOf(index, labelStyle);
      final slotWidth = chartWidth / values.length;
      final rect = Rect.fromLTWH(
        // 그래프 밖으로 나가는 라벨은 안쪽으로 밀린다 (fitInsideHorizontally)
        (slotWidth * (index + 0.5) - size.width / 2)
            .clamp(0, max(0, chartWidth - size.width))
            .toDouble(),
        -values[index] / maxValue * _maxBarHeight,
        size.width,
        size.height,
      );
      if (placed.values.any(rect.overlaps)) continue;
      placed[index] = rect;
    }
    return placed.keys.toSet();
  }

  Size _labelSizeOf(int index, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(
        text: widget.bars[index].confirmed.compactText,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
    )..layout();
    final size = painter.size;
    painter.dispose();
    return size;
  }

  BarTouchTooltipData _tooltipData(BuildContext context, TextStyle labelStyle) {
    final isBubble = _touchedIndex != null;
    return BarTouchTooltipData(
      tooltipMargin: 2,
      tooltipPadding: isBubble
          ? const EdgeInsets.symmetric(horizontal: 6, vertical: 4)
          : EdgeInsets.zero,
      maxContentWidth: 240,
      fitInsideHorizontally: true,
      fitInsideVertically: true,
      direction: TooltipDirection.top,
      getTooltipColor: (_) => isBubble ? context.label : Colors.transparent,
      getTooltipItem: (_, index, _, _) {
        final bar = widget.bars[index];
        return BarTooltipItem(
          isBubble
              ? '${widget.period.barTitle(bar.start)} ${bar.confirmed.primaryText}'
              : bar.confirmed.compactText,
          isBubble
              ? labelStyle.copyWith(color: context.systemBackground)
              : labelStyle,
        );
      },
    );
  }

  /// 축 라벨. 마지막 라벨에만 단위를 붙이고, 라벨을 생략하는 막대는 빈 문자열이다
  String _axisLabelOf(int index) {
    final start = widget.bars[index].start;
    final lastIndex = widget.bars.length - 1;
    switch (widget.period.unit) {
      case StatsPeriodUnit.day:
        if (start.day == 28) return '28일';
        return start.day == 1 || start.day % 7 == 0 ? '${start.day}' : '';
      case StatsPeriodUnit.month:
        return index == lastIndex ? '${start.month}월' : '${start.month}';
      case StatsPeriodUnit.year:
        if (index == lastIndex) return '${start.year}년';
        final step = (widget.bars.length / 6).ceil();
        return (lastIndex - index) % step == 0 ? '${start.year}' : '';
    }
  }
}
