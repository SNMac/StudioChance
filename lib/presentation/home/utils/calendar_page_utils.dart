import 'package:studio_chance/constants/data_constants.dart';

// 서머타임이 있는 시간대에서는 하루가 23시간이나 25시간인 날이 있어, 지난 시간으로 세거나 더하면
// 하루가 어긋난다. 그래서 날짜 수는 UTC로 세고, 날짜는 일(day)에 더해 만든다

/// [date]가 첫 열에 오는 3일 캘린더의 페이지. 첫 페이지(0)의 날짜는 [calendarStart]이고 한 페이지가
/// 하루다.
int calendarPageOf(DateTime date) =>
    _utcDateOf(date).difference(_utcDateOf(calendarStart)).inDays;

/// [page]의 날짜(자정). [calendarPageOf]의 반대다.
DateTime calendarDateOf(int page) =>
    DateTime(calendarStart.year, calendarStart.month, calendarStart.day + page);

DateTime _utcDateOf(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);
