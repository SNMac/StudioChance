import 'package:json_annotation/json_annotation.dart';

@JsonEnum(valueField: 'jsonValue')
enum ReservationStatus {
  pending('PENDING'),
  confirmed('CONFIRMED'),
  canceled('CANCELED');

  /// Firestore에 저장하는 값
  final String jsonValue;

  const ReservationStatus(this.jsonValue);

  String get displayName => switch (this) {
    ReservationStatus.pending => '입금 대기',
    ReservationStatus.confirmed => '예약 확정',
    ReservationStatus.canceled => '예약 취소',
  };
}
