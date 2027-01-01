import 'package:json_annotation/json_annotation.dart';

@JsonEnum(valueField: 'jsonValue')
enum UserRole {
  admin('ADMIN'),
  staff('STAFF'),
  viewer('VIEWER'),
  none('NONE');

  /// Firestore에 저장하는 값
  final String jsonValue;

  const UserRole(this.jsonValue);

  String get displayName => switch (this) {
    UserRole.admin => '관리자',
    UserRole.staff => '스태프',
    UserRole.viewer => '뷰어',
    UserRole.none => '역할 없음',
  };

  String get displayDescription => switch (this) {
    UserRole.admin => '점포 및 예약 관리·멤버 초대',
    UserRole.staff => '초대받은 점포의 예약 관리',
    UserRole.viewer => '초대받은 점포의 예약 확인',
    UserRole.none => '역할 없음',
  };
}
