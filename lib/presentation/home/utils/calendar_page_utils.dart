import 'package:studio_chance/common/utils/date_time_calendar_days.dart';
import 'package:studio_chance/constants/data_constants.dart';

/// [date]가 첫 열에 오는 3일 캘린더의 페이지. 첫 페이지(0)의 날짜는 [calendarStart]이고 한 페이지가
/// 하루다.
int calendarPageOf(DateTime date) => calendarStart.calendarDaysUntil(date);

/// [page]의 날짜(자정). [calendarPageOf]의 반대다.
DateTime calendarDateOf(int page) => calendarStart.addCalendarDays(page);
