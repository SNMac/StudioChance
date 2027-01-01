import 'package:studio_chance/domain/entities/holiday_calendar.dart';

/// 캘린더에서 색을 나누는 날짜 종류
enum CalendarDayKind { weekday, saturday, sundayOrHoliday }

/// [date]의 종류. 공휴일은 토요일과 겹쳐도 일요일과 똑같이 표시한다.
///
/// 공휴일 달력을 아직 불러오지 못했거나 없는 연도는 요일로만 정한다. 요금에 영향을 주는 경우는
/// 예약 창이 따로 안내한다.
CalendarDayKind calendarDayKindOf(DateTime date, HolidayCalendar holidays) {
  if (date.weekday == DateTime.sunday || (holidays.isHoliday(date) ?? false)) {
    return CalendarDayKind.sundayOrHoliday;
  }
  return date.weekday == DateTime.saturday
      ? CalendarDayKind.saturday
      : CalendarDayKind.weekday;
}
