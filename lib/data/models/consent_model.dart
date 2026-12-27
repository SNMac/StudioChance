import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'consent_model.freezed.dart';
part 'consent_model.g.dart';

/// 계정 문서에 저장한 동의 기록 `{version, agreedAt}` (ADR-0010)
///
/// 동의 시각은 언제 동의했는지 남겨 두는 용도라 앱은 읽지 않는다.
@freezed
abstract class ConsentModel with _$ConsentModel {
  const factory ConsentModel({required int version}) = _ConsentModel;

  factory ConsentModel.fromJson(Map<String, dynamic> json) =>
      _$ConsentModelFromJson(json);

  /// 지금 동의한 기록. 모양은 firestore.rules의 `isValidConsent`와 같아야 한다
  static Map<String, dynamic> agreedNow({required int version}) => {
    'version': version,
    'agreedAt': FieldValue.serverTimestamp(),
  };
}
