import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';

part 'reservation_stats.freezed.dart';

/// 예약 건수와 금액.
///
/// 건수는 고른 점포 전체를, 금액은 그중 관리자인 점포만 더한다. 금액은 관리자만
/// 보므로 관리자인 점포가 하나도 없으면 [amount]가 null이다.
@freezed
abstract class ReservationTally with _$ReservationTally {
  const factory ReservationTally({required int count, required int? amount}) =
      _ReservationTally;
}

/// 막대그래프의 막대 하나 — [start]부터 기간 단위 하나만큼의 확정 예약
@freezed
abstract class StatsBar with _$StatsBar {
  const factory StatsBar({
    required DateTime start,
    required ReservationTally confirmed,
  }) = _StatsBar;
}

/// 고객 한 명의 방문 횟수. 이름과 전화번호가 모두 같으면 같은 고객이다
@freezed
abstract class CustomerVisits with _$CustomerVisits {
  const factory CustomerVisits({
    required String name,
    required String phone,
    required int count,
  }) = _CustomerVisits;
}

/// 점포 하나의 매출과 방문자. 관리자가 아닌 점포는 [revenue]가 null이다
@freezed
abstract class StoreStats with _$StoreStats {
  const factory StoreStats({
    required UserStoreInfo store,
    required int? revenue,
    required int visitors,
  }) = _StoreStats;
}

/// 고른 기간의 예약 통계
@freezed
abstract class ReservationStats with _$ReservationStats {
  const ReservationStats._();

  const factory ReservationStats({
    required ReservationTally confirmed,
    required ReservationTally pending,
    required ReservationTally canceled,

    /// 지난 기간의 확정 예약. 전체 기간(년)은 비교할 기간이 없어, 서버에 닿지 못하면
    /// 구할 수 없어 null이다
    required ReservationTally? previousConfirmed,
    required List<StatsBar> bars,

    /// 플랫폼별 확정 예약 건수. 예약이 없는 플랫폼도 0으로 담는다
    required Map<ReservationPlatform, int> platformCounts,

    /// 방문 횟수가 많은 순 상위 [topCustomerCount]명
    required List<CustomerVisits> topCustomers,

    /// 고른 점포 순서 그대로의 점포별 매출과 방문자
    required List<StoreStats> stores,

    /// 고른 기간과 무관하게 지금을 기준으로 한 확정 예약. 서버에 닿지 못하면 null이다
    required ReservationTally? today,
    required ReservationTally? thisMonth,
    required ReservationTally? thisYear,

    /// 서버에 닿지 못해 기기에 저장된 예약으로 집계한 점포가 있는지. 이 기기에서 연 적
    /// 없는 기간은 저장된 예약이 없거나 일부뿐이라 실제보다 적을 수 있다
    required bool isFromCache,
  }) = _ReservationStats;

  static const topCustomerCount = 5;

  int get adminStoreCount => stores.where((s) => s.revenue != null).length;

  /// 금액을 볼 수 있는지 — 고른 점포 중 관리자인 점포가 하나라도 있는지
  bool get canSeeAmount => adminStoreCount > 0;

  /// 일부 점포에서만 관리자인지. 금액의 범위가 고른 점포 전체가 아님을 알려야 한다
  bool get isPartlyAdmin => canSeeAmount && adminStoreCount < stores.length;

  /// 고른 기간에 상태를 가리지 않고 예약이 하나도 없는지
  bool get isEmpty => confirmed.count + pending.count + canceled.count == 0;
}
