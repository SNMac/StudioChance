import 'package:flutter_test/flutter_test.dart';

import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/presentation/home/utils/calendar_page_utils.dart';

/// 한국에는 서머타임이 없어 하루가 늘 24시간이다. 하루가 23·25시간인 날이 있는 시간대는
/// `TZ=America/New_York fvm flutter test <이 파일>`로 확인한다
void main() {
  for (final (name, date) in [
    ('첫날', calendarStart),
    ('마지막 날', calendarLastDay),
    ('윤년 2월 29일', DateTime(2028, 2, 29)),
    ('윤년 3월 1일', DateTime(2028, 3)),
    ('한 해의 마지막 날', DateTime(2027, 12, 31)),
    ('새해 첫날', DateTime(2028)),
    ('여름', DateTime(2027, 7, 15)),
  ]) {
    test('$name의 페이지를 날짜로 되돌리면 같은 날이다', () {
      expect(calendarDateOf(calendarPageOf(date)), date);
    });
  }

  test('첫날은 0페이지이고, 날짜가 하루 지나면 페이지도 하나 는다', () {
    expect(calendarPageOf(calendarStart), 0);
    var day = calendarStart;
    while (day.isBefore(calendarEnd)) {
      final nextDay = DateTime(day.year, day.month, day.day + 1);
      expect(calendarPageOf(nextDay) - calendarPageOf(day), 1, reason: '$day');
      day = nextDay;
    }
  });
}
