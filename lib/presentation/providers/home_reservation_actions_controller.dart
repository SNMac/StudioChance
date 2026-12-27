import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/use_cases/reservation_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/action_runner.dart';

part 'home_reservation_actions_controller.g.dart';

@riverpod
class HomeReservationActionsController
    extends _$HomeReservationActionsController
    with ActionRunner {
  final _logger = Logger();

  @override
  FutureOr<void> build() {}

  /// [original]은 예약 창을 열 때의 예약이다. [reservation]과 점포가 다르면 예약을 옮긴다.
  ///
  /// 실제로 저장한 예약을 돌려준다. 저장하지 못했으면 null이고, 다른 저장·삭제 메서드가 false를
  /// 돌려줄 때처럼 이유는 상태의 오류로 알린다. 시간이 겹치는 예약이 있어 저장하지 않은 것도
  /// 실패이며, [allowOverlap]이 true면 겹쳐도 저장한다.
  Future<Reservation?> updateReservation(
    Reservation reservation, {
    required Reservation original,
    bool applyCurrentPrice = false,
    bool allowOverlap = false,
  }) async {
    Reservation? saved;
    await runAction('예약 수정', () async {
      final result = await ref
          .read(reservationUseCaseProvider)
          .updateReservation(
            original: original,
            reservation: reservation,
            applyCurrentPrice: applyCurrentPrice,
            allowOverlap: allowOverlap,
          );
      return result.map((reservation) => saved = reservation);
    });
    return saved;
  }

  Future<bool> createReservation(
    Reservation reservation, {
    bool allowOverlap = false,
  }) {
    return runAction(
      '예약 생성',
      () => ref
          .read(reservationUseCaseProvider)
          .createReservation(
            reservation: reservation,
            allowOverlap: allowOverlap,
          ),
    );
  }

  /// 점포의 공간 옵션 목록 조회 (요금 자동 계산용).
  Future<List<SpaceOption>?> getStoreSpaceOptions(String storeId) async {
    final result = await ref
        .read(storeUseCaseProvider)
        .getSpaceOptions(storeId);
    return result.fold((e) {
      _logger.e('점포 공간 옵션 조회 실패', error: e);
      return null;
    }, (spaces) => spaces);
  }

  Future<bool> deleteReservation(Reservation reservation) {
    return runAction(
      '예약 삭제',
      () => ref
          .read(reservationUseCaseProvider)
          .deleteReservation(
            storeId: reservation.storeSummary.id,
            reservationId: reservation.id,
          ),
    );
  }

  /// 동일 고객(예약자명 + 연락처)의 해당 점포 예약 수 조회.
  ///
  /// 실패 시 1 반환 (최소 1번째 예약으로 표시).
  Future<int> getReservationCountByCustomer({
    required String storeId,
    required String customerName,
    required String customerPhone,
  }) async {
    final result = await ref
        .read(reservationUseCaseProvider)
        .getReservationCountByCustomer(
          storeId: storeId,
          customerName: customerName,
          customerPhone: customerPhone,
        );
    return result.fold((e) {
      _logger.e('고객 예약 수 조회 실패', error: e);
      return 1;
    }, (count) => count);
  }
}
