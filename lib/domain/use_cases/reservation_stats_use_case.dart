import 'package:collection/collection.dart';
import 'package:fpdart/fpdart.dart';

import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/enums/stats_period_unit.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/common/exceptions/reservation_exceptions.dart';
import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/domain/entities/stats_period.dart';
import 'package:studio_chance/domain/entities/stats_reservation.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';
import 'package:studio_chance/domain/repository_interfaces/reservation_stats_repository.dart';

typedef _ServerTotals = ({
  ReservationTally? previous,
  ReservationTally? today,
  ReservationTally? thisMonth,
  ReservationTally? thisYear,
});

abstract interface class ReservationStatsUseCase {
  /// [stores]에서 [period]의 예약을 집계한다
  ///
  /// 금액은 [stores] 중 관리자인 점포 것만 더하고 건수와 방문자는 전체를 더한다.
  /// [now]는 방문 여부와 오늘·이번 달·올해의 기준이다. 오프라인이면 실패하지 않고
  /// 기기에 저장된 예약으로 집계한다 ([ReservationStats.isFromCache]).
  Future<Either<Exception, ReservationStats>> getStats({
    required StatsPeriod period,
    required List<UserStoreInfo> stores,
    required DateTime now,
  });
}

class ReservationStatsUseCaseImpl implements ReservationStatsUseCase {
  final ReservationStatsRepository _repository;

  ReservationStatsUseCaseImpl(this._repository);

  @override
  Future<Either<Exception, ReservationStats>> getStats({
    required StatsPeriod period,
    required List<UserStoreInfo> stores,
    required DateTime now,
  }) async {
    final adminStoreIds = _adminStoreIdsOf(stores);

    // 서로 기다릴 필요가 없는 조회라 먼저 모두 시작해 두고 차례로 받는다
    final reservationsF = _getReservations(stores, period);
    final serverTotalsF = _getServerTotals(stores, period, now);

    return TaskEither<Exception, ReservationStats>.Do(($) async {
      final (:reservations, :isFromCache) = await $(
        TaskEither(() => reservationsF),
      );
      final serverTotals = await $(TaskEither(() => serverTotalsF));

      final byStatus = reservations.groupListsBy((r) => r.status);
      final confirmed = byStatus[ReservationStatus.confirmed] ?? const [];
      ReservationTally tallyOfStatus(ReservationStatus status) =>
          _tallyOf(byStatus[status] ?? const [], adminStoreIds);

      return ReservationStats(
        confirmed: tallyOfStatus(ReservationStatus.confirmed),
        pending: tallyOfStatus(ReservationStatus.pending),
        canceled: tallyOfStatus(ReservationStatus.canceled),
        previousConfirmed: serverTotals.previous,
        bars: _barsOf(confirmed, adminStoreIds, period, now),
        platformCounts: {
          for (final platform in ReservationPlatform.values)
            platform: confirmed.where((r) => r.platform == platform).length,
        },
        topCustomers: _topCustomersOf(confirmed, now),
        stores: _storeStatsOf(confirmed, stores),
        today: serverTotals.today,
        thisMonth: serverTotals.thisMonth,
        thisYear: serverTotals.thisYear,
        isFromCache: isFromCache,
      );
    }).run();
  }

  Future<
    Either<Exception, ({List<StatsReservation> reservations, bool isFromCache})>
  >
  _getReservations(List<UserStoreInfo> stores, StatsPeriod period) =>
      TaskEither.traverseList(
            stores,
            (store) => TaskEither(
              () => _repository.getReservations(
                storeId: store.id,
                start: period.start,
                end: period.end,
              ),
            ),
          )
          .map(
            (byStore) => (
              reservations: byStore.expand((e) => e.reservations).toList(),
              isFromCache: byStore.any((e) => e.isFromCache),
            ),
          )
          .run();

  /// 지난 기간과 오늘·이번 달·올해. 서버만 답할 수 있는 집계 쿼리로 구한다.
  ///
  /// 서버에 닿지 못하면 실패로 돌리지 않고 값만 비운다. 고른 기간의 예약은 Firestore가
  /// 기기에 저장해 둔 것으로 답하므로 오프라인에서도 그래프를 보여줄 수 있다
  Future<Either<Exception, _ServerTotals>> _getServerTotals(
    List<UserStoreInfo> stores,
    StatsPeriod period,
    DateTime now,
  ) {
    final previous = period.previous;
    return TaskEither.traverseList([
          if (previous != null) (previous.start, previous.end),
          (
            DateTime(now.year, now.month, now.day),
            DateTime(now.year, now.month, now.day + 1),
          ),
          (DateTime(now.year, now.month), DateTime(now.year, now.month + 1)),
          (DateTime(now.year), DateTime(now.year + 1)),
        ], (range) => _getConfirmedTally(stores, range.$1, range.$2))
        .map<_ServerTotals>(
          (tallies) => (
            previous: previous == null ? null : tallies.first,
            today: tallies[tallies.length - 3],
            thisMonth: tallies[tallies.length - 2],
            thisYear: tallies.last,
          ),
        )
        .orElse<Exception>(
          (error) => error is ReservationNetworkException
              ? TaskEither.right((
                  previous: null,
                  today: null,
                  thisMonth: null,
                  thisYear: null,
                ))
              : TaskEither.left(error),
        )
        .run();
  }

  /// 점포별 집계 쿼리를 합친 [start] 이상 [end] 미만의 확정 예약
  TaskEither<Exception, ReservationTally> _getConfirmedTally(
    List<UserStoreInfo> stores,
    DateTime start,
    DateTime end,
  ) =>
      TaskEither.traverseList(
        stores,
        (store) => TaskEither(
          () => _repository.getConfirmedTotals(
            storeId: store.id,
            start: start,
            end: end,
          ),
        ).map((totals) => (store: store, totals: totals)),
      ).map((byStore) {
        final ofAdmin = byStore.where((e) => e.store.role == UserRole.admin);
        return ReservationTally(
          count: byStore.map((e) => e.totals.count).sum,
          amount: ofAdmin.isEmpty
              ? null
              : ofAdmin.map((e) => e.totals.totalPrice).sum,
        );
      });

  Set<String> _adminStoreIdsOf(List<UserStoreInfo> stores) => {
    for (final store in stores)
      if (store.role == UserRole.admin) store.id,
  };

  ReservationTally _tallyOf(
    Iterable<StatsReservation> reservations,
    Set<String> adminStoreIds,
  ) => ReservationTally(
    count: reservations.length,
    amount: adminStoreIds.isEmpty
        ? null
        : reservations
              .where((r) => adminStoreIds.contains(r.storeId))
              .map((r) => r.totalPrice)
              .sum,
  );

  /// 방문 횟수 상위 고객. 이용 시작이 지난 확정 예약만 방문으로 센다. 횟수가 같으면
  /// 화면을 다시 열어도 순서가 바뀌지 않도록 이름과 전화번호 순으로 둔다
  List<CustomerVisits> _topCustomersOf(
    List<StatsReservation> confirmed,
    DateTime now,
  ) {
    final visits = confirmed
        .where((r) => r.startTime.isBefore(now))
        .groupListsBy((r) => (name: r.customerName, phone: r.customerPhone));
    final customers = [
      for (final MapEntry(:key, :value) in visits.entries)
        CustomerVisits(name: key.name, phone: key.phone, count: value.length),
    ];
    return customers
        .sorted(
          (a, b) => [
            b.count.compareTo(a.count),
            a.name.compareTo(b.name),
            a.phone.compareTo(b.phone),
          ].firstWhere((order) => order != 0, orElse: () => 0),
        )
        .take(ReservationStats.topCustomerCount)
        .toList();
  }

  List<StoreStats> _storeStatsOf(
    List<StatsReservation> confirmed,
    List<UserStoreInfo> stores,
  ) {
    final byStore = confirmed.groupListsBy((r) => r.storeId);
    return [
      for (final store in stores)
        StoreStats(
          store: store,
          revenue: _tallyOf(byStore[store.id] ?? const [], {
            if (store.role == UserRole.admin) store.id,
          }).amount,
          visitors: (byStore[store.id] ?? const []).map((r) => r.headCount).sum,
        ),
    ];
  }

  List<StatsBar> _barsOf(
    List<StatsReservation> confirmed,
    Set<String> adminStoreIds,
    StatsPeriod period,
    DateTime now,
  ) {
    final byBarStart = confirmed.groupListsBy(
      (r) => period.barStartOf(r.startTime),
    );
    return [
      for (final start in _barStartsOf(byBarStart.keys, period, now))
        StatsBar(
          start: start,
          confirmed: _tallyOf(byBarStart[start] ?? const [], adminStoreIds),
        ),
    ];
  }

  /// 막대들의 시작 시각. 전체 기간(년)은 확정 예약이 있는 해와 올해를 모두 덮는 만큼만 만든다
  List<DateTime> _barStartsOf(
    Iterable<DateTime> occupied,
    StatsPeriod period,
    DateTime now,
  ) {
    switch (period.unit) {
      case StatsPeriodUnit.day:
        final dayCount = DateTime(period.year, period.month + 1, 0).day;
        return [
          for (var day = 1; day <= dayCount; day++)
            DateTime(period.year, period.month, day),
        ];
      case StatsPeriodUnit.month:
        return [
          for (var month = 1; month <= 12; month++)
            DateTime(period.year, month),
        ];
      case StatsPeriodUnit.year:
        final years = [now.year, ...occupied.map((start) => start.year)];
        return [
          for (var year = years.min; year <= years.max; year++) DateTime(year),
        ];
    }
  }
}
