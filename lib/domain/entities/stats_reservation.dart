import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';

part 'stats_reservation.freezed.dart';

/// 통계 집계에 쓰는 값만 담은 예약. 작성자를 담지 않아 사용자 문서를 읽지 않는다
@freezed
abstract class StatsReservation with _$StatsReservation {
  const factory StatsReservation({
    required String storeId,
    required ReservationStatus status,
    required String customerName,
    required String customerPhone,
    required int headCount,
    required DateTime startTime,
    required ReservationPlatform platform,
    required int totalPrice,
  }) = _StatsReservation;
}
