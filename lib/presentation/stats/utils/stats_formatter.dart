import 'package:studio_chance/common/enums/stats_period_unit.dart';
import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/domain/entities/stats_period.dart';
import 'package:studio_chance/presentation/commons/extensions/price_formatter.dart';

extension StatsPeriodFormatter on StatsPeriod {
  /// 고른 기간. 예: "2025년 10월", "2025년", "전체 기간"
  String get title => switch (unit) {
    StatsPeriodUnit.day => '$year년 $month월',
    StatsPeriodUnit.month => '$year년',
    StatsPeriodUnit.year => '전체 기간',
  };

  /// 비교하는 지난 기간. 예: "지난달", "작년"
  String get previousTitle => switch (unit) {
    StatsPeriodUnit.day => '지난달',
    StatsPeriodUnit.month => '작년',
    StatsPeriodUnit.year => '',
  };

  /// 막대 하나의 기간. 예: "10월 5일", "10월", "2025년"
  String barTitle(DateTime start) => switch (unit) {
    StatsPeriodUnit.day => '${start.month}월 ${start.day}일',
    StatsPeriodUnit.month => '${start.month}월',
    StatsPeriodUnit.year => '${start.year}년',
  };
}

extension ReservationTallyFormatter on ReservationTally {
  /// 금액을 볼 수 있으면 금액, 아니면 건수. 예: "33,400,000원", "642건"
  String get primaryText => amount?.formattedPrice ?? countText;

  String get countText => '${count.formattedAmount}건';

  /// 그래프 막대 위에 쓰는 짧은 값. 예: "345만", "66건"
  String get compactText => amount?.compactAmount ?? countText;
}
