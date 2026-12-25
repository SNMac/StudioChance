import 'package:flutter_test/flutter_test.dart';

import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/enums/stats_period_unit.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/common/exceptions/reservation_exceptions.dart';
import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/domain/entities/stats_period.dart';
import 'package:studio_chance/domain/entities/stats_reservation.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';
import 'package:studio_chance/domain/use_cases/reservation_stats_use_case.dart';

import '../../helpers/either_expectations.dart';
import '../../helpers/fake_reservation_stats_repository.dart';

UserStoreInfo _store(String id, {UserRole role = UserRole.admin}) =>
    UserStoreInfo(
      id: id,
      name: '점포 $id',
      role: role,
      color: StoreColor.red,
      memo: '',
    );

StatsReservation _reservation(
  DateTime startTime, {
  String storeId = 's1',
  ReservationStatus status = ReservationStatus.confirmed,
  int totalPrice = 10000,
  String customerName = '김민준',
  String customerPhone = '01012345678',
  int headCount = 2,
  ReservationPlatform platform = ReservationPlatform.naver,
}) => StatsReservation(
  storeId: storeId,
  status: status,
  customerName: customerName,
  customerPhone: customerPhone,
  headCount: headCount,
  startTime: startTime,
  platform: platform,
  totalPrice: totalPrice,
);

void main() {
  late FakeReservationStatsRepository repository;
  late ReservationStatsUseCase useCase;

  /// 2025년 12월 10일 15시를 지금으로 둔다
  final now = DateTime(2025, 12, 10, 15);
  const october = StatsPeriod(unit: StatsPeriodUnit.day, year: 2025, month: 10);
  const year2025 = StatsPeriod(
    unit: StatsPeriodUnit.month,
    year: 2025,
    month: 10,
  );
  const allYears = StatsPeriod(
    unit: StatsPeriodUnit.year,
    year: 2025,
    month: 10,
  );

  setUp(() {
    repository = FakeReservationStatsRepository();
    useCase = ReservationStatsUseCaseImpl(repository);
  });

  Future<ReservationStats> statsOf(
    StatsPeriod period, {
    List<UserStoreInfo>? stores,
  }) async => expectRight(
    await useCase.getStats(
      period: period,
      stores: stores ?? [_store('s1')],
      now: now,
    ),
  );

  group('기간 경계와 막대', () {
    test('일: 고른 달의 날짜마다 막대가 있고 달 밖의 예약은 빠진다', () async {
      repository.reservations.addAll([
        _reservation(DateTime(2025, 9, 30, 23, 59), totalPrice: 1),
        _reservation(DateTime(2025, 10, 1), totalPrice: 20000),
        _reservation(DateTime(2025, 10, 31, 23, 59), totalPrice: 30000),
        _reservation(DateTime(2025, 11, 1), totalPrice: 2),
      ]);

      final stats = await statsOf(october);

      expect(stats.bars, hasLength(31));
      expect(stats.bars.first.start, DateTime(2025, 10, 1));
      expect(stats.bars.first.confirmed.amount, 20000);
      expect(stats.bars[1].confirmed.amount, 0);
      expect(stats.bars.last.start, DateTime(2025, 10, 31));
      expect(stats.bars.last.confirmed.amount, 30000);
      expect(stats.confirmed.amount, 50000);
    });

    test('월: 고른 해의 열두 달 막대이고 앞으로의 예약도 더한다', () async {
      repository.reservations.addAll([
        _reservation(DateTime(2024, 12, 31, 23, 59), totalPrice: 1),
        _reservation(DateTime(2025, 1, 1), totalPrice: 20000),
        _reservation(DateTime(2025, 1, 31, 23), totalPrice: 5000),
        _reservation(DateTime(2025, 12, 31, 23, 59), totalPrice: 30000),
        _reservation(DateTime(2026, 1, 1), totalPrice: 2),
      ]);

      final stats = await statsOf(year2025);

      expect(stats.bars, hasLength(12));
      expect(stats.bars.first.confirmed.amount, 25000);
      expect(stats.bars.last.start, DateTime(2025, 12));
      expect(stats.bars.last.confirmed.amount, 30000);
      expect(stats.confirmed.amount, 55000);
    });

    test('년: 첫 확정 예약의 해부터 마지막 해까지 빈 해도 막대로 채운다', () async {
      repository.reservations.addAll([
        _reservation(DateTime(2023, 5, 1), totalPrice: 20000),
        _reservation(DateTime(2026, 2, 1), totalPrice: 30000),
      ]);

      final stats = await statsOf(allYears);

      expect(
        [for (final bar in stats.bars) (bar.start.year, bar.confirmed.amount)],
        [(2023, 20000), (2024, 0), (2025, 0), (2026, 30000)],
      );
    });

    test('년: 확정 예약이 지난 해에만 있어도 올해 막대까지 보여준다', () async {
      repository.reservations.add(_reservation(DateTime(2024, 5, 1)));

      final stats = await statsOf(allYears);

      expect([for (final bar in stats.bars) bar.start.year], [2024, 2025]);
    });
  });

  group('상태별 분류', () {
    test('매출은 확정만 더하고 입금 대기와 취소는 따로 센다', () async {
      repository.reservations.addAll([
        _reservation(DateTime(2025, 10, 1), totalPrice: 20000),
        _reservation(DateTime(2025, 10, 2), totalPrice: 30000),
        _reservation(
          DateTime(2025, 10, 3),
          status: ReservationStatus.pending,
          totalPrice: 700,
        ),
        _reservation(
          DateTime(2025, 10, 4),
          status: ReservationStatus.canceled,
          totalPrice: 800,
        ),
      ]);

      final stats = await statsOf(october);

      expect(stats.confirmed, const ReservationTally(count: 2, amount: 50000));
      expect(stats.pending, const ReservationTally(count: 1, amount: 700));
      expect(stats.canceled, const ReservationTally(count: 1, amount: 800));
    });
  });

  group('지난 기간과 오늘·이번 달·올해', () {
    test('일은 지난달, 월은 작년과 비교하고 년은 비교하지 않는다', () async {
      repository.reservations.addAll([
        _reservation(DateTime(2024, 9, 1), totalPrice: 1000),
        _reservation(DateTime(2025, 9, 30, 23, 59), totalPrice: 20000),
        _reservation(DateTime(2025, 10, 1), totalPrice: 300000),
      ]);

      final day = await statsOf(october);
      final month = await statsOf(year2025);
      final year = await statsOf(allYears);

      expect(
        day.previousConfirmed,
        const ReservationTally(count: 1, amount: 20000),
      );
      expect(
        month.previousConfirmed,
        const ReservationTally(count: 1, amount: 1000),
      );
      expect(year.previousConfirmed, isNull);
    });

    test('1월의 지난달은 작년 12월이다', () async {
      repository.reservations.add(
        _reservation(DateTime(2024, 12, 31), totalPrice: 20000),
      );

      final stats = await statsOf(
        const StatsPeriod(unit: StatsPeriodUnit.day, year: 2025, month: 1),
      );

      expect(stats.previousConfirmed?.amount, 20000);
    });

    test('오늘·이번 달·올해는 고른 기간과 무관하고 앞으로의 예약도 더한다', () async {
      repository.reservations.addAll([
        _reservation(DateTime(2024, 12, 31, 23, 59), totalPrice: 1),
        _reservation(DateTime(2025, 1, 1), totalPrice: 1000),
        _reservation(DateTime(2025, 12, 1), totalPrice: 20000),
        _reservation(DateTime(2025, 12, 10), totalPrice: 300000),
        _reservation(DateTime(2025, 12, 10, 23, 59), totalPrice: 300000),
        _reservation(DateTime(2025, 12, 11), totalPrice: 4000000),
        _reservation(DateTime(2026, 1, 1), totalPrice: 2),
      ]);

      final stats = await statsOf(october);

      expect(stats.today, const ReservationTally(count: 2, amount: 600000));
      expect(
        stats.thisMonth,
        const ReservationTally(count: 4, amount: 4620000),
      );
      expect(stats.thisYear, const ReservationTally(count: 5, amount: 4621000));
    });
  });

  test('플랫폼별로 확정 예약만 세고 예약이 없는 플랫폼은 0건이다', () async {
    repository.reservations.addAll([
      _reservation(DateTime(2025, 10, 1)),
      _reservation(DateTime(2025, 10, 2)),
      _reservation(
        DateTime(2025, 10, 3),
        platform: ReservationPlatform.yanolja,
      ),
      _reservation(
        DateTime(2025, 10, 4),
        platform: ReservationPlatform.spaceCloud,
        status: ReservationStatus.canceled,
      ),
    ]);

    final stats = await statsOf(october);

    expect(stats.platformCounts, {
      ReservationPlatform.naver: 2,
      ReservationPlatform.spaceCloud: 0,
      ReservationPlatform.yanolja: 1,
      ReservationPlatform.other: 0,
    });
  });

  group('고객 방문 횟수', () {
    test('이름과 전화번호가 모두 같아야 같은 고객이고 여러 점포를 합친다', () async {
      repository.reservations.addAll([
        _reservation(DateTime(2025, 10, 1)),
        _reservation(DateTime(2025, 10, 2), storeId: 's2'),
        _reservation(DateTime(2025, 10, 3), customerPhone: '01099999999'),
        _reservation(DateTime(2025, 10, 4), customerName: '이서연'),
      ]);

      final stats = await statsOf(
        october,
        stores: [
          _store('s1'),
          _store('s2', role: UserRole.staff),
        ],
      );

      expect(
        stats.topCustomers.first,
        const CustomerVisits(name: '김민준', phone: '01012345678', count: 2),
      );
      expect(stats.topCustomers, hasLength(3));
    });

    test('이용 시작이 지난 확정 예약만 방문이다', () async {
      repository.reservations.addAll([
        _reservation(DateTime(2025, 12, 10, 14, 59)),
        _reservation(DateTime(2025, 12, 10, 15, 1)),
        _reservation(DateTime(2025, 12, 9), status: ReservationStatus.pending),
        _reservation(DateTime(2025, 12, 8), status: ReservationStatus.canceled),
      ]);

      final stats = await statsOf(year2025);

      expect([for (final c in stats.topCustomers) c.count], [1]);
    });

    test('방문이 많은 순으로 다섯 명까지만 담는다', () async {
      for (final (name, count) in [
        ('가', 1),
        ('나', 6),
        ('다', 3),
        ('라', 5),
        ('마', 2),
        ('바', 4),
      ]) {
        for (var i = 0; i < count; i++) {
          repository.reservations.add(
            _reservation(DateTime(2025, 10, 1 + i), customerName: name),
          );
        }
      }

      final stats = await statsOf(october);

      expect(
        [for (final c in stats.topCustomers) (c.name, c.count)],
        [('나', 6), ('라', 5), ('바', 4), ('다', 3), ('마', 2)],
      );
    });
  });

  group('점포별 비교와 역할', () {
    setUp(() {
      repository.reservations.addAll([
        _reservation(DateTime(2025, 10, 1), totalPrice: 20000, headCount: 3),
        _reservation(
          DateTime(2025, 10, 2),
          totalPrice: 700,
          headCount: 100,
          status: ReservationStatus.canceled,
        ),
        _reservation(
          DateTime(2025, 10, 3),
          storeId: 's2',
          totalPrice: 5000,
          headCount: 4,
        ),
      ]);
    });

    test('매출과 방문자를 고른 점포 순서대로 담고 확정 예약만 더한다', () async {
      final stats = await statsOf(
        october,
        stores: [_store('s2'), _store('s1')],
      );

      expect(
        [for (final s in stats.stores) (s.store.id, s.revenue, s.visitors)],
        [('s2', 5000, 4), ('s1', 20000, 3)],
      );
    });

    test('일부만 관리자면 금액은 관리자인 점포만, 건수와 방문자는 전체를 더한다', () async {
      final stats = await statsOf(
        october,
        stores: [
          _store('s1'),
          _store('s2', role: UserRole.staff),
        ],
      );

      expect(stats.confirmed, const ReservationTally(count: 2, amount: 20000));
      expect(stats.bars[2].confirmed.count, 1);
      expect(stats.bars[2].confirmed.amount, 0);
      expect(stats.thisYear, const ReservationTally(count: 2, amount: 20000));
      expect(
        [for (final s in stats.stores) (s.store.id, s.revenue, s.visitors)],
        [('s1', 20000, 3), ('s2', null, 4)],
      );
    });

    test('모두 스태프·뷰어면 금액이 없고 건수만 있다', () async {
      final stats = await statsOf(
        october,
        stores: [
          _store('s1', role: UserRole.viewer),
          _store('s2', role: UserRole.staff),
        ],
      );

      expect(stats.confirmed, const ReservationTally(count: 2, amount: null));
      expect(stats.canceled, const ReservationTally(count: 1, amount: null));
      expect(stats.thisYear, const ReservationTally(count: 2, amount: null));
      expect(stats.bars.first.confirmed.amount, isNull);
    });
  });

  group('실패', () {
    test('예약을 불러오지 못하면 그 예외를 돌려준다', () async {
      final error = ReservationNetworkException(message: '네트워크 오류');
      repository.reservationsError = error;

      final result = await useCase.getStats(
        period: october,
        stores: [_store('s1')],
        now: now,
      );

      expect(expectLeft(result), error);
    });

    test('집계 쿼리가 네트워크 말고 다른 이유로 실패하면 그 예외를 돌려준다', () async {
      final error = ReservationTransactionException(message: '인덱스 없음');
      repository.totalsError = error;

      final result = await useCase.getStats(
        period: october,
        stores: [_store('s1')],
        now: now,
      );

      expect(expectLeft(result), error);
    });

    test('오프라인이면 서버 합계만 비우고 기기에 저장된 예약으로 집계한다', () async {
      repository.reservations.add(
        _reservation(DateTime(2025, 10, 1), totalPrice: 20000),
      );
      repository.isOffline = true;

      final stats = await statsOf(october);

      expect(stats.isFromCache, isTrue);
      expect(stats.confirmed.amount, 20000);
      expect(stats.bars.first.confirmed.amount, 20000);
      expect(stats.previousConfirmed, isNull);
      expect(stats.today, isNull);
      expect(stats.thisMonth, isNull);
      expect(stats.thisYear, isNull);
    });

    test('합계만 네트워크 오류로 실패하면 서버에서 받은 예약은 저장본으로 표시하지 않는다', () async {
      repository.totalsError = ReservationNetworkException(message: '네트워크 오류');

      final stats = await statsOf(october);

      expect(stats.isFromCache, isFalse);
      expect(stats.today, isNull);
    });
  });
}
