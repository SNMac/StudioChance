import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:studio_chance/domain/entities/reservation_ocr_result.dart';
import 'package:studio_chance/common/enums/reservation_platform.dart';

part 'reservation_ocr_result_model.freezed.dart';
part 'reservation_ocr_result_model.g.dart';

/// 시각 뒤에 붙은 시간대(`Z`, `+09:00`, `+0900`). 날짜만 있는 값의 `-31`은 해당하지 않는다
final _timeZoneSuffix = RegExp(
  r'([ T]\d{2}[\d:.]*) ?(?:Z|[+-]\d{2}(?::?\d{2})?)$',
  caseSensitive: false,
);

/// 스크린샷에 적힌 시각을 그대로 기기 현지 시각으로 읽는다. 프롬프트는 시간대 없이 요구하지만
/// 모델이 붙여 돌려주기도 하고, 그대로 파싱하면 UTC로 바뀌어 예약 시각이 어긋난다.
/// 직접 고르는 시각과 같이 분 단위로 맞추려고 초 이하는 버린다
DateTime? _parseDateTimeNullable(Object? value) {
  if (value == null) return null;
  return DateTime.tryParse(
    value.toString().replaceFirstMapped(_timeZoneSuffix, (match) => match[1]!),
  )?.copyWith(second: 0, millisecond: 0, microsecond: 0);
}

ReservationPlatform? _parsePlatform(Object? raw) {
  if (raw == null) return null;
  final upper = raw.toString().toUpperCase();
  return ReservationPlatform.values
          .where((p) => p.jsonValue == upper)
          .firstOrNull ??
      ReservationPlatform.other;
}

@freezed
abstract class ReservationOcrResultModel with _$ReservationOcrResultModel {
  const ReservationOcrResultModel._();

  const factory ReservationOcrResultModel({
    @JsonKey(name: 'platform', fromJson: _parsePlatform)
    ReservationPlatform? platform,
    String? customerName,
    String? customerPhone,
    @JsonKey(fromJson: _parseDateTimeNullable) DateTime? startTime,
    @JsonKey(fromJson: _parseDateTimeNullable) DateTime? endTime,
    bool? isAllDay,
    int? headCount,
    String? memo,
    String? storeName,
    String? spaceName,
  }) = _ReservationOcrResultModel;

  factory ReservationOcrResultModel.fromJson(Map<String, dynamic> json) =>
      _$ReservationOcrResultModelFromJson(json);

  ReservationOcrResult toEntity() {
    return ReservationOcrResult(
      platform: platform,
      customerName: customerName,
      customerPhone: customerPhone,
      startTime: startTime,
      endTime: endTime,
      isAllDay: isAllDay,
      headCount: headCount,
      memo: memo,
      storeName: storeName,
      spaceName: spaceName,
    );
  }
}
