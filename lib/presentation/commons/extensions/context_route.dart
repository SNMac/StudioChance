import 'package:material_ui/material_ui.dart';

extension ContextRoute on BuildContext {
  /// 이 화면이 맨 위에 열려 있는지. 처리를 마친 뒤 화면을 닫거나 다음 화면을 열기 전에 본다.
  ///
  /// `mounted`만으로는 부족하다. 처리하는 동안 사용자가 뒤로 가면 닫히는 애니메이션이 끝날 때까지
  /// `mounted`라서, 그때 pop하면 아래 화면까지 닫힌다
  bool get isCurrentScreen => ModalRoute.isCurrentOf(this) ?? false;
}
