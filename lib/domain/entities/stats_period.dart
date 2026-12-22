import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:studio_chance/common/enums/stats_period_unit.dart';
import 'package:studio_chance/constants/data_constants.dart';

part 'stats_period.freezed.dart';

/// 예약 통계에서 고른 기간. [unit]에 따라 범위와 막대 하나의 길이가 달라진다.
/// - 일: 고른 달의 날짜별
/// - 월: 고른 해의 월별
/// - 년: 전체 기간의 연도별
@freezed
abstract class StatsPeriod with _$StatsPeriod {
  const StatsPeriod._();

  const factory StatsPeriod({
    required StatsPeriodUnit unit,
    required int year,

    /// 단위가 일일 때만 범위에 쓴다. 단위를 월·년으로 바꿨다가 돌아와도 고른 달이
    /// 남도록 다른 단위에서도 유지한다
    required int month,
  }) = _StatsPeriod;

  /// 범위의 시작 (포함)
  DateTime get start => switch (unit) {
    StatsPeriodUnit.day => DateTime(year, month),
    StatsPeriodUnit.month => DateTime(year),
    StatsPeriodUnit.year => DateTime(calendarMinYear),
  };

  /// 범위의 끝 (제외)
  DateTime get end => switch (unit) {
    StatsPeriodUnit.day => DateTime(year, month + 1),
    StatsPeriodUnit.month => DateTime(year + 1),
    StatsPeriodUnit.year => DateTime(calendarMaxYear + 1),
  };

  /// 비교할 지난 기간. 전체 기간(년)은 비교할 기간이 없어 null이다
  StatsPeriod? get previous => switch (unit) {
    StatsPeriodUnit.day when month == 1 => copyWith(year: year - 1, month: 12),
    StatsPeriodUnit.day => copyWith(month: month - 1),
    StatsPeriodUnit.month => copyWith(year: year - 1),
    StatsPeriodUnit.year => null,
  };

  /// [date]가 들어가는 막대의 시작 시각
  DateTime barStartOf(DateTime date) => switch (unit) {
    StatsPeriodUnit.day => DateTime(date.year, date.month, date.day),
    StatsPeriodUnit.month => DateTime(date.year, date.month),
    StatsPeriodUnit.year => DateTime(date.year),
  };

  bool contains(DateTime date) => !date.isBefore(start) && date.isBefore(end);
}
