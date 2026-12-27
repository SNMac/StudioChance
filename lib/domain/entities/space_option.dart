import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:uuid/uuid.dart';

import 'package:studio_chance/domain/entities/price_setting.dart';

part 'space_option.freezed.dart';

@freezed
abstract class SpaceOption with _$SpaceOption {
  const factory SpaceOption({
    required String id,
    required String name,
    required PriceSetting priceSetting,
  }) = _SpaceOption;

  factory SpaceOption.empty() => SpaceOption(
    id: const Uuid().v4(),
    name: '',
    priceSetting: PriceSetting.empty(),
  );
}

extension SpaceOptionLookup on List<SpaceOption> {
  /// [spaceOptionId]의 공간. null이거나 찾지 못하면(점포에서 지운 공간) 첫 번째 공간,
  /// 목록이 비어 있으면 null.
  SpaceOption? spaceFor(String? spaceOptionId) =>
      where((s) => s.id == spaceOptionId).firstOrNull ?? firstOrNull;
}
