import 'package:flutter_test/flutter_test.dart';
import 'package:studio_chance/domain/entities/holiday_calendar.dart';
import 'package:studio_chance/presentation/home/utils/calendar_day_kind.dart';

void main() {
  const holidays = HolidayCalendar(
    daysByYear: {
      2026: {
        '2026-08-15': ['광복절'],
        '2026-08-17': ['대체공휴일'],
      },
    },
  );

  test('요일에 따라 평일·토요일·일요일로 나눈다', () {
    expect(
      calendarDayKindOf(DateTime(2026, 8, 21), holidays),
      CalendarDayKind.weekday,
    );
    expect(
      calendarDayKindOf(DateTime(2026, 8, 22), holidays),
      CalendarDayKind.saturday,
    );
    expect(
      calendarDayKindOf(DateTime(2026, 8, 23), holidays),
      CalendarDayKind.sundayOrHoliday,
    );
  });

  test('공휴일은 평일이든 토요일이든 일요일과 같다', () {
    // 2026년 광복절은 토요일이고 월요일에 쉰다
    expect(
      calendarDayKindOf(DateTime(2026, 8, 15), holidays),
      CalendarDayKind.sundayOrHoliday,
    );
    expect(
      calendarDayKindOf(DateTime(2026, 8, 17), holidays),
      CalendarDayKind.sundayOrHoliday,
    );
  });

  test('공휴일 달력이 없는 연도는 요일로만 정한다', () {
    expect(
      calendarDayKindOf(DateTime(2025, 8, 15), holidays),
      CalendarDayKind.weekday,
    );
    expect(
      calendarDayKindOf(DateTime(2027, 5, 1), holidays),
      CalendarDayKind.saturday,
    );
    expect(
      calendarDayKindOf(DateTime(2027, 8, 15), holidays),
      CalendarDayKind.sundayOrHoliday,
    );
  });
}
