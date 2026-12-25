import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:studio_chance/constants/data_constants.dart';

part 'time_slot.freezed.dart';

/// 요일 그룹의 시간대 하나와 그 요금.
///
/// [isAllDay]면 시간대와 관계없이 하루 전체(00:00~24:00)에 적용되고 [startTime]·[endTime]은
/// 쓰지 않는다. 하루종일 예약 전용 요금이 아니므로 시간 지정 예약에도 적용된다.
@freezed
abstract class TimeSlot with _$TimeSlot {
  const factory TimeSlot({
    required bool isAllDay,
    required int startTime,
    required int endTime,
    required int price,
    required bool isHourly,
    required bool isPerPerson,
  }) = _TimeSlot;

  factory TimeSlot.empty() => const TimeSlot(
    isAllDay: false,
    startTime: 360,
    endTime: 1080,
    price: emptyValue,
    isHourly: true,
    isPerPerson: false,
  );
}
