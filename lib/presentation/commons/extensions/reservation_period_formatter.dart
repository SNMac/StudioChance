import 'package:material_ui/material_ui.dart';
import 'package:studio_chance/common/utils/date_time_calendar_days.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/presentation/commons/extensions/time_formatter.dart';

extension ReservationPeriodFormatter on Reservation {
  /// 입금·확정 안내문에 쓰는 예약 시간. 분은 0이 아닐 때만 쓴다
  /// 예: "2026년 05월 01일 (금) 14시 30분 ~ 16시 (1시간 30분)", "2026년 05월 01일 (금) 하루종일"
  String get noticePeriod {
    if (isAllDay) {
      // iCal 관례: 종일 endTime = 다음날 자정(exclusive) → -1일 보정
      final lastDay = endTime.addCalendarDays(-1);
      return DateUtils.isSameDay(startTime, lastDay)
          ? '${_date(startTime)} 하루종일'
          : '${_date(startTime)} ~ ${_date(lastDay)}';
    }
    final end = DateUtils.isSameDay(startTime, endTime)
        ? _time(endTime)
        : '${_date(endTime)} ${_time(endTime)}';
    // 요금과 같이 시계 시각으로 잰다. 서머타임 전환일에는 지난 시간과 한 시간 다르다
    final duration = startTime.clockMinutesUntil(endTime).formattedDuration;
    return '${_date(startTime)} ${_time(startTime)} ~ $end ($duration)';
  }
}

String _date(DateTime date) =>
    '${date.year}년 ${_twoDigits(date.month)}월 ${_twoDigits(date.day)}일 '
    '(${date.weekdayLabel})';

String _time(DateTime time) => time.minute == 0
    ? '${_twoDigits(time.hour)}시'
    : '${_twoDigits(time.hour)}시 ${_twoDigits(time.minute)}분';

String _twoDigits(int value) => value.toString().padLeft(2, '0');
