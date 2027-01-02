import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:studio_chance/constants/data_constants.dart';

part 'time_slot.freezed.dart';

/// 요일 그룹의 시간대 하나와 그 요금.
///
/// [isAllDay]면 시간대와 관계없이 하루 전체(00:00~24:00)에 적용되고 [startTime]·[endTime]은
/// 쓰지 않는다. 하루종일 예약 전용 요금이 아니므로 시간 지정 예약에도 적용된다.
@freezed
abstract class TimeSlot with _$TimeSlot {
  const TimeSlot._();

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

  /// 적용되는 시작 시각(분). 하루종일이면 [startTime]과 관계없이 0이다
  int get effectiveStart => isAllDay ? 0 : startTime;

  /// 적용되는 끝 시각(분). 저장된 [endTime] 0은 하위 호환을 위해 하루의 끝으로 본다
  int get effectiveEnd => isAllDay || endTime == 0 ? minutesPerDay : endTime;

  /// 요금을 입력했는지 여부 ([emptyValue]면 입력하지 않은 것이다)
  bool get hasPrice => price >= 0;

  /// 시작이 끝보다 앞서는지 여부. 아니면 어떤 예약과도 겹치지 않는다
  bool get hasValidRange => effectiveStart < effectiveEnd;
}
