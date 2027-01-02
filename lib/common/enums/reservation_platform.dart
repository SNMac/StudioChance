import 'package:json_annotation/json_annotation.dart';

@JsonEnum(valueField: 'jsonValue')
enum ReservationPlatform {
  naver('NAVER'),
  spaceCloud('SPACECLOUD'),
  yanolja('YANOLJA'),
  other('OTHER');

  /// Firestore에 저장하는 값
  final String jsonValue;

  const ReservationPlatform(this.jsonValue);

  String get displayName => switch (this) {
    ReservationPlatform.naver => '네이버 예약',
    ReservationPlatform.spaceCloud => '스페이스클라우드',
    ReservationPlatform.yanolja => 'NOL(야놀자)',
    ReservationPlatform.other => '기타',
  };
}
