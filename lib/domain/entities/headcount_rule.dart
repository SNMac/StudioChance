import 'package:freezed_annotation/freezed_annotation.dart';

part 'headcount_rule.freezed.dart';

@freezed
abstract class HeadcountRule with _$HeadcountRule {
  const HeadcountRule._();

  const factory HeadcountRule({
    required int headcountBase,
    required int headcountExtraPrice,
    required bool isHeadcountHourly,
    required bool isHeadcountPerPerson,
  }) = _HeadcountRule;

  /// 기준 인원과 추가 인원 요금을 모두 입력했는지 여부
  bool get isComplete => headcountBase >= 0 && headcountExtraPrice >= 0;
}
