import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/common/utils/date_time_clamp.dart';
import 'package:studio_chance/domain/entities/reservation.dart';

part 'reservation_ocr_result.freezed.dart';

@freezed
abstract class ReservationOcrResult with _$ReservationOcrResult {
  const ReservationOcrResult._();

  const factory ReservationOcrResult({
    ReservationPlatform? platform,
    String? customerName,
    String? customerPhone,
    DateTime? startTime,
    DateTime? endTime,
    bool? isAllDay,
    int? headCount,
    String? memo,
    String? storeName,
    String? spaceName,
  }) = _ReservationOcrResult;

  /// 예약할 수 있는 범위의 입실·퇴실 시각. 캘린더에서 볼 수 없는 날짜는 읽지 못한 것으로 본다
  DateTime? get bookableStartTime =>
      startTime?.ifWithin(earliestReservationStart, latestReservationStart);
  DateTime? get bookableEndTime =>
      endTime?.ifWithin(earliestReservationEnd, latestReservationEnd);
}
