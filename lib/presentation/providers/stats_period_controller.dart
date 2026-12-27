import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/enums/stats_period_unit.dart';
import 'package:studio_chance/domain/entities/stats_period.dart';

part 'stats_period_controller.g.dart';

/// 예약 통계에서 고른 기간. 올해의 월별로 시작하고, 탭을 떠나도 고른 기간을 유지한다
@Riverpod(keepAlive: true)
class StatsPeriodController extends _$StatsPeriodController {
  @override
  StatsPeriod build() {
    final now = DateTime.now();
    return StatsPeriod(
      unit: StatsPeriodUnit.month,
      year: now.year,
      month: now.month,
    );
  }

  void selectUnit(StatsPeriodUnit unit) => state = state.copyWith(unit: unit);

  void selectYearMonth(int year, int month) =>
      state = state.copyWith(year: year, month: month);
}
