import 'package:material_ui/material_ui.dart';

extension TabularFiguresTextStyle on TextStyle {
  /// 숫자의 폭을 모두 같게 한 스타일. 쓸 곳은 docs/ui-patterns.md "고정 폭 숫자"
  TextStyle get tabularFigures =>
      copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
