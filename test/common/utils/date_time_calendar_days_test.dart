import 'package:flutter_test/flutter_test.dart';

import 'package:studio_chance/common/utils/date_time_calendar_days.dart';

/// 한국에는 서머타임이 없어 서머타임 테스트가 늘 통과한다. 하루가 23·25시간인 날이 있는 시간대는
/// `TZ=America/New_York fvm flutter test <이 파일>`로 확인한다
void main() {
  for (final (name, from, days, to) in [
    ('월말을 넘는다', DateTime(2026, 4, 30), 1, DateTime(2026, 5)),
    ('연말을 넘는다', DateTime(2026, 12, 31), 1, DateTime(2027)),
    ('윤년의 2월 29일로 간다', DateTime(2028, 2, 28), 1, DateTime(2028, 2, 29)),
    ('평년은 2월 29일을 건너뛴다', DateTime(2027, 2, 28), 1, DateTime(2027, 3)),
    ('여러 달을 넘는다', DateTime(2026, 1, 31), 59, DateTime(2026, 3, 31)),
    ('서머타임이 시작하는 날을 지난다', DateTime(2027, 3, 14), 1, DateTime(2027, 3, 15)),
    ('서머타임이 끝나는 날을 지난다', DateTime(2027, 11, 7), 1, DateTime(2027, 11, 8)),
  ]) {
    test('$name: 날짜를 옮기고, 되돌리고, 날짜 수를 센다', () {
      expect(from.addCalendarDays(days), to);
      expect(to.addCalendarDays(-days), from);
      expect(from.calendarDaysUntil(to), days);
      expect(to.calendarDaysUntil(from), -days);
    });
  }

  test('날짜를 옮겨도 시·분은 그대로다', () {
    expect(
      DateTime(2027, 3, 13, 14, 30).addCalendarDays(1),
      DateTime(2027, 3, 14, 14, 30),
    );
    expect(
      DateTime(2027, 11, 8, 14, 30).addCalendarDays(-1),
      DateTime(2027, 11, 7, 14, 30),
    );
  });

  test('0일을 옮기면 그대로다', () {
    final time = DateTime(2026, 5, 1, 14, 30);
    expect(time.addCalendarDays(0), time);
  });

  test('날짜 수는 시각이 아니라 날짜로 센다', () {
    final lateNight = DateTime(2026, 5, 1, 23, 59);
    expect(lateNight.calendarDaysUntil(DateTime(2026, 5, 1)), 0);
    expect(lateNight.calendarDaysUntil(DateTime(2026, 5, 2)), 1);
    expect(DateTime(2026, 5, 2).calendarDaysUntil(lateNight), -1);
  });

  for (final (name, from, to, minutes) in [
    ('같은 날', DateTime(2026, 5, 1, 14, 30), DateTime(2026, 5, 1, 16), 90),
    ('자정을 넘는 경우', DateTime(2026, 5, 1, 22, 30), DateTime(2026, 5, 2, 1), 150),
    ('초가 붙은 경우', DateTime(2026, 5, 1, 13, 0, 45), DateTime(2026, 5, 1, 14), 60),
    (
      '서머타임이 시작하는 시각을 걸친 경우',
      DateTime(2027, 3, 14, 1),
      DateTime(2027, 3, 14, 4),
      180,
    ),
    (
      '서머타임이 끝나는 시각을 걸친 경우',
      DateTime(2027, 11, 7),
      DateTime(2027, 11, 7, 4),
      240,
    ),
  ]) {
    test('시계 시각의 차이를 분으로 센다: $name', () {
      expect(from.clockMinutesUntil(to), minutes);
      expect(to.clockMinutesUntil(from), -minutes);
    });
  }
}
