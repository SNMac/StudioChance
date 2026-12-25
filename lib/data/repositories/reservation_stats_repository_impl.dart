import 'package:fpdart/fpdart.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/utils/exception_utils.dart';
import 'package:studio_chance/data/data_sources/reservation_data_source.dart';
import 'package:studio_chance/domain/entities/stats_reservation.dart';
import 'package:studio_chance/domain/repository_interfaces/reservation_stats_repository.dart';

part 'reservation_stats_repository_impl.g.dart';

/// 통계용 예약 조회. 작성자를 화면에 쓰지 않으므로 `ReservationRepositoryImpl`과 달리
/// 사용자 문서를 읽지 않는다
class ReservationStatsRepositoryImpl implements ReservationStatsRepository {
  final Logger _logger = Logger();

  final ReservationDataSource _dataSource;

  ReservationStatsRepositoryImpl(this._dataSource);

  @override
  Future<
    Either<Exception, ({List<StatsReservation> reservations, bool isFromCache})>
  >
  getReservations({
    required String storeId,
    required DateTime start,
    required DateTime end,
  }) async {
    try {
      final (:reservations, :isFromCache) = await _dataSource
          .getReservationsWithSource(storeId, start, end);
      final entities = [
        for (final model in reservations)
          StatsReservation(
            storeId: storeId,
            status: model.status,
            customerName: model.customerName,
            customerPhone: model.customerPhone,
            headCount: model.headCount,
            startTime: model.startTime,
            platform: model.platform,
            totalPrice: model.totalPrice,
          ),
      ];
      return right((reservations: entities, isFromCache: isFromCache));
    } catch (e) {
      _logger.e('통계용 예약 조회 실패');
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, ({int count, int totalPrice})>> getConfirmedTotals({
    required String storeId,
    required DateTime start,
    required DateTime end,
  }) async {
    try {
      return right(await _dataSource.getConfirmedTotals(storeId, start, end));
    } catch (e) {
      _logger.e('확정 예약 합계 조회 실패');
      return left(toException(e));
    }
  }
}

@riverpod
ReservationStatsRepository reservationStatsRepository(Ref ref) =>
    ReservationStatsRepositoryImpl(ref.watch(reservationDataSourceProvider));
