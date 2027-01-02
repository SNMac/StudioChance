import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/common/enums/store_color.dart';

part 'store_form_state.freezed.dart';

@freezed
abstract class StoreFormState with _$StoreFormState {
  const StoreFormState._();

  const factory StoreFormState({
    @Default('') String name,
    @Default('') String address,
    @Default('') String addressDetail,
    @Default('') String addressGuide,
    @Default('') String memo,
    @Default(StoreColor.red) StoreColor color,
    @Default([]) List<SpaceOption> spaceOptions,
    @Default('') String bankName,
    @Default('') String bankAccountNumber,
    @Default('') String bankAccountHolder,
    @Default('') String paymentNotes,
    @Default('') String confirmationNotes,

    @Default(AsyncData(null)) AsyncValue<void> status,
  }) = _StoreFormState;

  /// 필수 입력값만 체크. 공백만 입력한 값은 비어 있는 것으로 본다
  bool get isValid =>
      name.trim().isNotEmpty &&
      (address.trim().isNotEmpty || addressDetail.trim().isNotEmpty) &&
      spaceOptions.isNotEmpty &&
      spaceOptions.every((s) => s.name.trim().isNotEmpty);
}
