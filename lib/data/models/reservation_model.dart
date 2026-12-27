import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:studio_chance/common/converters/timestamp_converter.dart';
import 'package:studio_chance/data/models/price_settings_model.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/store_member_info.dart';
import 'package:studio_chance/domain/entities/store_summary.dart';
import 'package:studio_chance/common/enums/payment_method.dart';
import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/enums/user_role.dart';

part 'reservation_model.freezed.dart';
part 'reservation_model.g.dart';

@freezed
abstract class ReservationModel with _$ReservationModel {
  const ReservationModel._();

  const factory ReservationModel({
    @JsonKey(includeToJson: false) required String id,
    required String storeId,
    required String writerId,
    required ReservationStatus status,
    required String customerName,
    required int headCount,
    required String customerPhone,
    required String memo,
    required bool isAllDay,
    @TimestampConverter() required DateTime startTime,
    @TimestampConverter() required DateTime endTime,
    required ReservationPlatform platform,
    required PaymentMethod paymentMethod,
    required int calculatedPrice,
    required int priceAdjustment,
    required int totalPrice,
    required UserRole writerRole,
    String? spaceOptionId,
    @JsonKey(includeIfNull: false) PriceSettingsModel? priceSettings,
    @JsonKey(includeIfNull: false) List<String>? holidayDates,
    @JsonKey(includeIfNull: false) @TimestampConverter() DateTime? createdAt,
  }) = _ReservationModel;

  factory ReservationModel.fromJson(Map<String, dynamic> json) =>
      _$ReservationModelFromJson(json);

  factory ReservationModel.fromEntity(Reservation entity) {
    return ReservationModel(
      id: entity.id,
      storeId: entity.storeSummary.id,
      writerId: entity.writer.user.id,
      status: entity.status,
      customerName: entity.customerName,
      headCount: entity.headCount,
      customerPhone: entity.customerPhone,
      memo: entity.memo,
      isAllDay: entity.isAllDay,
      startTime: entity.startTime,
      endTime: entity.endTime,
      platform: entity.platform,
      paymentMethod: entity.paymentMethod,
      calculatedPrice: entity.calculatedPrice,
      priceAdjustment: entity.priceAdjustment,
      totalPrice: entity.totalPrice,
      writerRole: entity.writer.role,
      spaceOptionId: entity.spaceOptionId,
      priceSettings: entity.priceSetting == null
          ? null
          : PriceSettingsModel.fromEntity(entity.priceSetting!),
      holidayDates: entity.holidayDates,
      createdAt: entity.createdAt,
    );
  }

  /// 사용자가 예약 창에서 입력하는 필드
  static const _inputFields = {
    'status',
    'customerName',
    'headCount',
    'customerPhone',
    'memo',
    'isAllDay',
    'startTime',
    'endTime',
    'platform',
    'paymentMethod',
    'priceAdjustment',
    'spaceOptionId',
  };

  /// 저장할 때 입력값과 저장된 요금표·공휴일 스냅샷으로 다시 계산하는 필드
  static const _computedFields = {
    'calculatedPrice',
    'totalPrice',
    'priceSettings',
    'holidayDates',
  };

  /// 예약 수정 가능 필드만 반환 (allowlist 방식)
  /// - 새 불변 필드가 추가되어도 [_inputFields]·[_computedFields]에 넣지 않는 한 자동으로 제외된다.
  Map<String, dynamic> toUpdateJson() =>
      _pickFields({..._inputFields, ..._computedFields});

  /// 사용자가 입력한 내용이 [other]와 같은지 여부. 다른 멤버가 먼저 고쳤는지 확인할 때 쓴다
  ///
  /// 다시 계산하는 필드는 비교하지 않는다. 덮어써도 사라지는 내용이 없고, 화면과 서버의 계산
  /// 결과가 다르면 한 창에서 두 번 저장할 때 충돌로 잘못 판정한다.
  bool hasSameInputAs(ReservationModel other) => const DeepCollectionEquality()
      .equals(_pickFields(_inputFields), other._pickFields(_inputFields));

  Map<String, dynamic> _pickFields(Set<String> fields) => {
    for (final entry in toJson().entries)
      if (fields.contains(entry.key)) entry.key: entry.value,
  };

  Reservation toEntity(StoreSummary storeSummary, StoreMemberInfo writer) {
    return Reservation(
      id: id,
      storeSummary: storeSummary,
      writer: writer,
      status: status,
      customerName: customerName,
      headCount: headCount,
      customerPhone: customerPhone,
      memo: memo,
      isAllDay: isAllDay,
      startTime: startTime,
      endTime: endTime,
      platform: platform,
      paymentMethod: paymentMethod,
      calculatedPrice: calculatedPrice,
      priceAdjustment: priceAdjustment,
      totalPrice: totalPrice,
      spaceOptionId: spaceOptionId,
      priceSetting: priceSettings?.toEntity(),
      holidayDates: holidayDates,
      createdAt: createdAt,
    );
  }
}
