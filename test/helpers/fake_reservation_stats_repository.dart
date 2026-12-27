import 'package:fpdart/fpdart.dart';

import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/exceptions/reservation_exceptions.dart';
import 'package:studio_chance/domain/entities/stats_reservation.dart';
import 'package:studio_chance/domain/repository_interfaces/reservation_stats_repository.dart';

/// 메모리에 담은 예약에서 점포와 기간으로 걸러 돌려주는 Repository.
/// UseCase가 넘긴 기간이 틀리면 결과 값이 달라져 드러난다.
class FakeReservationStatsRepository implements ReservationStatsRepository {
  final List<StatsReservation> reservations = [];

  /// 설정하면 해당 조회가 이 예외로 실패한다
  Exception? reservationsError;
  Exception? totalsError;

  /// 서버에 닿지 못하는 상태. 예약은 저장본으로 답하고 서버만 답할 수 있는 합계는 실패한다
  bool isOffline = false;

  /// 설정하면 이것이 끝날 때까지 예약 조회가 답하지 않는다
  Future<void>? reservationsGate;

  /// 예약을 조회한 횟수. 점포마다 한 번씩 는다
  int reservationsQueryCount = 0;

  Iterable<StatsReservation> _inRange(
    String storeId,
    DateTime start,
    DateTime end,
  ) => reservations.where(
    (r) =>
        r.storeId == storeId &&
        !r.startTime.isBefore(start) &&
        r.startTime.isBefore(end),
  );

  @override
  Future<
    Either<Exception, ({List<StatsReservation> reservations, bool isFromCache})>
  >
  getReservations({
    required String storeId,
    required DateTime start,
    required DateTime end,
  }) async {
    reservationsQueryCount++;
    await reservationsGate;
    if (reservationsError case final error?) return left(error);
    return right((
      reservations: _inRange(storeId, start, end).toList(),
      isFromCache: isOffline,
    ));
  }

  @override
  Future<Either<Exception, ({int count, int totalPrice})>> getConfirmedTotals({
    required String storeId,
    required DateTime start,
    required DateTime end,
  }) async {
    if (totalsError case final error?) return left(error);
    if (isOffline) {
      return left(ReservationNetworkException(message: '네트워크 오류'));
    }
    final confirmed = _inRange(
      storeId,
      start,
      end,
    ).where((r) => r.status == ReservationStatus.confirmed);
    return right((
      count: confirmed.length,
      totalPrice: confirmed.fold(0, (sum, r) => sum + r.totalPrice),
    ));
  }
}
