import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/exceptions/reservation_exceptions.dart';
import 'package:studio_chance/data/repositories/reservation_stats_repository_impl.dart';
import 'package:studio_chance/domain/entities/stats_reservation.dart';

import '../../helpers/either_expectations.dart';
import '../../helpers/fake_data.dart';
import '../../helpers/mocks.dart';

void main() {
  const storeId = 'store-123';
  final start = DateTime(2026, 6);
  final end = DateTime(2026, 7);

  late MockReservationDataSource dataSource;
  late ReservationStatsRepositoryImpl repository;

  setUp(() {
    dataSource = MockReservationDataSource();
    repository = ReservationStatsRepositoryImpl(dataSource);
  });

  group('getReservations', () {
    test('예약에서 집계에 쓰는 값을 옮기고 기기에 저장된 결과인지 알린다', () async {
      final model = fakeReservationModel.copyWith(
        status: ReservationStatus.canceled,
        customerName: '김영희',
        customerPhone: '010-9876-5432',
        headCount: 7,
        startTime: DateTime(2026, 6, 10, 14),
        platform: ReservationPlatform.naver,
        calculatedPrice: 40000,
        totalPrice: 35000,
      );
      when(() => dataSource.getReservationsWithSource(storeId, start, end))
          .thenAnswer((_) async => (reservations: [model], isFromCache: true));

      final result = expectRight(
        await repository.getReservations(
          storeId: storeId,
          start: start,
          end: end,
        ),
      );

      expect(result.reservations, [
        StatsReservation(
          storeId: storeId,
          status: ReservationStatus.canceled,
          customerName: '김영희',
          customerPhone: '010-9876-5432',
          headCount: 7,
          startTime: DateTime(2026, 6, 10, 14),
          platform: ReservationPlatform.naver,
          totalPrice: 35000,
        ),
      ]);
      expect(result.isFromCache, isTrue);
    });

    // 예약이 없는 것으로 보이면 통계가 0으로 나온다
    test('조회하지 못하면 빈 목록이 아니라 그 이유를 알린다', () async {
      when(() => dataSource.getReservationsWithSource(storeId, start, end))
          .thenThrow(ReservationNetworkException(message: '오프라인'));

      final result = await repository.getReservations(
        storeId: storeId,
        start: start,
        end: end,
      );

      expect(expectLeft(result), isA<ReservationNetworkException>());
    });
  });

  group('getConfirmedTotals', () {
    test('요청한 점포와 기간의 합계를 돌려준다', () async {
      when(() => dataSource.getConfirmedTotals(storeId, start, end))
          .thenAnswer((_) async => (count: 3, totalPrice: 120000));

      final result = await repository.getConfirmedTotals(
        storeId: storeId,
        start: start,
        end: end,
      );

      expect(expectRight(result), (count: 3, totalPrice: 120000));
    });

    test('합계를 구하지 못하면 0이 아니라 그 이유를 알린다', () async {
      when(() => dataSource.getConfirmedTotals(storeId, start, end))
          .thenThrow(ReservationNetworkException(message: '오프라인'));

      final result = await repository.getConfirmedTotals(
        storeId: storeId,
        start: start,
        end: end,
      );

      expect(expectLeft(result), isA<ReservationNetworkException>());
    });
  });
}
