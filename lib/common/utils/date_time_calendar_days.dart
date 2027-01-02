/// 달력의 날짜 단위 계산
///
/// 서머타임이 있는 시간대에서는 하루가 23시간이나 25시간인 날이 있어, `Duration(days: 1)`을 더하거나
/// 지난 시간으로 날짜 수를 세면 하루가 어긋난다
extension DateTimeCalendarDays on DateTime {
  /// 시·분은 그대로 두고 날짜만 [days]일 옮긴 시각. 음수면 이전 날짜로 옮긴다
  DateTime addCalendarDays(int days) =>
      DateTime(year, month, day + days, hour, minute);

  /// 이 날짜부터 [other]의 날짜까지의 날짜 수. 시각은 보지 않으며, [other]가 이르면 음수다
  int calendarDaysUntil(DateTime other) => DateTime.utc(
    other.year,
    other.month,
    other.day,
  ).difference(DateTime.utc(year, month, day)).inDays;
}
