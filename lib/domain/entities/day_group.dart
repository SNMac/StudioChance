import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/domain/entities/headcount_rule.dart';
import 'package:studio_chance/domain/entities/time_slot.dart';
import 'package:studio_chance/common/enums/weekday.dart';

part 'day_group.freezed.dart';

@freezed
abstract class DayGroup with _$DayGroup {
  const DayGroup._();

  const factory DayGroup({
    required List<Weekday> days,
    required HeadcountRule headcountRule,
    required List<TimeSlot> timeSlots,
  }) = _DayGroup;

  factory DayGroup.empty() => DayGroup(
    days: [],
    headcountRule: HeadcountRule(
      headcountBase: emptyValue,
      headcountExtraPrice: emptyValue,
      isHeadcountHourly: true,
      isHeadcountPerPerson: true,
    ),
    timeSlots: [TimeSlot.empty()],
  );

  /// 요금 계산에 쓸 수 있는 요일 그룹인지 여부.
  ///
  /// 인원별 요금과 모든 시간대의 요금을 입력했고, 시간대마다 시작이 끝보다 앞서야 한다.
  /// 요일을 고르지 않은 그룹은 계산에 쓰이지 않으므로 검사하지 않는다.
  bool get isValid =>
      days.isEmpty ||
      (headcountRule.isComplete &&
          timeSlots.every((slot) => slot.hasPrice && slot.hasValidRange));
}
