/// 예약 통계의 기간 단위 — 막대 하나가 나타내는 기간
enum StatsPeriodUnit {
  day,
  month,
  year;

  String get displayName => switch (this) {
    StatsPeriodUnit.day => '일',
    StatsPeriodUnit.month => '월',
    StatsPeriodUnit.year => '년',
  };
}
