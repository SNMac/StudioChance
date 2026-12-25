import 'package:fpdart/fpdart.dart';

import 'package:studio_chance/domain/entities/stats_reservation.dart';

abstract interface class ReservationStatsRepository {
  /// [start] 이상 [end] 미만에 이용을 시작하는 점포 예약. 상태를 가리지 않는다.
  ///
  /// 서버에 닿지 못하면 실패하지 않고 기기에 저장된 예약을 돌려주며 `isFromCache`가
  /// true다. 저장된 예약은 실제보다 적을 수 있다
  Future<
    Either<Exception, ({List<StatsReservation> reservations, bool isFromCache})>
  >
  getReservations({
    required String storeId,
    required DateTime start,
    required DateTime end,
  });

  /// [start] 이상 [end] 미만에 이용을 시작하는 확정 예약의 건수와 최종 요금 합.
  /// 예약을 불러오지 않고 서버에서 합산하므로 오프라인이면 실패한다
  Future<Either<Exception, ({int count, int totalPrice})>> getConfirmedTotals({
    required String storeId,
    required DateTime start,
    required DateTime end,
  });
}
