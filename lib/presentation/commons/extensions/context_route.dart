import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/widgets/tab_stack.dart';

extension ContextRoute on BuildContext {
  /// 이 화면이 맨 위에 열려 있는지. 처리를 마친 뒤 화면을 닫거나 다음 화면을 열기 전에 본다.
  ///
  /// `mounted`만으로는 부족하다. 처리하는 동안 사용자가 뒤로 가면 닫히는 애니메이션이 끝날 때까지
  /// `mounted`라서, 그때 pop하면 아래 화면까지 닫힌다
  bool get isCurrentScreen {
    if (!(ModalRoute.isCurrentOf(this) ?? false)) return false;
    // 탭 안의 화면은 그 탭의 Navigator에 있다. 확인 창이나 점포 수정처럼 탭 전체를 덮은
    // 화면은 바깥 Navigator에 있어 따로 본다
    final tabs = StatefulNavigationShell.maybeOf(this);
    return tabs == null || (ModalRoute.isCurrentOf(tabs.context) ?? false);
  }

  /// 이 화면이 속한 탭이 보이는지. 불러오기를 기다렸다가 다음 화면을 열기 전에 본다.
  /// 탭을 옮겨도 화면이 남아 `mounted`라서, 확인하지 않으면 다른 탭을 보는 동안 열린다
  bool get isInVisibleTab =>
      getInheritedWidgetOfExactType<TabScope>()?.isActive ?? true;

  /// 이 화면이 속한 탭이 보일 때까지 기다린다. 기다리는 동안 화면이 닫힐 수 있으므로 끝난 뒤
  /// `mounted`를 다시 본다
  Future<void> untilTabVisible() async =>
      getInheritedWidgetOfExactType<TabScope>()?.untilActive();
}
