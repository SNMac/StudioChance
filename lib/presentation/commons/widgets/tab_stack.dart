import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// 하단 탭바의 탭들을 겹쳐 두고 [currentIndex]의 탭만 보여준다.
///
/// 숨긴 탭도 버리지 않아 스크롤 위치·고른 값이 남는다. 탭을 바꾸면 새 탭이 이전 탭 위로
/// 서서히 나타난다
class TabStack extends StatefulWidget {
  const TabStack({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  State<TabStack> createState() => _TabStackState();
}

class _TabStackState extends State<TabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: 1,
  );
  late final CurvedAnimation _opacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );

  /// 새 탭이 다 나타날 때까지 그 뒤에 보여줄 이전 탭
  int? _previousIndex;

  /// 탭마다 뒤로 가기로 닫을 화면이나 모달이 있는지
  final Map<int, bool> _canHandlePop = {};

  /// 숨은 탭이 다시 보이기를 기다리는 것들 ([TabScope.untilActive])
  final Map<int, Completer<void>> _activations = {};

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status.isCompleted) setState(() => _previousIndex = null);
    });
  }

  @override
  void didUpdateWidget(TabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex == widget.currentIndex) return;
    _previousIndex = oldWidget.currentIndex;
    _controller.forward(from: 0);
    _activations.remove(widget.currentIndex)?.complete();
    // Android는 앱이 뒤로 가기를 처리할지 미리 알려 둔 대로 따른다. 탭만 바꾸면 Navigator가
    // 알리지 않으므로, 남아 있던 모달을 두고 앱이 내려가지 않게 새 탭의 상태를 알린다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      NavigationNotification(
        canHandlePop: _canHandlePop[widget.currentIndex] ?? false,
      ).dispatch(context);
    });
  }

  Future<void> _untilActive(int index) => index == widget.currentIndex
      ? Future.value()
      : _activations.putIfAbsent(index, Completer.new).future;

  @override
  void dispose() {
    _opacity.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.currentIndex;
    final previous = _previousIndex;

    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          if (i != current && i != previous) _buildTab(i),
        if (previous != null) _buildTab(previous),
        _buildTab(current),
      ],
    );
  }

  Widget _buildTab(int index) {
    final isActive = index == widget.currentIndex;

    return TabScope(
      key: ValueKey(index),
      isActive: isActive,
      untilActive: () => _untilActive(index),
      child: Offstage(
        offstage: !isActive && index != _previousIndex,
        child: TickerMode(
          enabled: isActive,
          child: IgnorePointer(
            ignoring: !isActive,
            // 숨은 탭의 입력란에 포커스가 남으면 다른 탭 위에 키보드가 계속 떠 있다
            child: ExcludeFocus(
              excluding: !isActive,
              child: FadeTransition(
                opacity: isActive ? _opacity : kAlwaysCompleteAnimation,
                child: NotificationListener<NavigationNotification>(
                  onNotification: (notification) {
                    _canHandlePop[index] = notification.canHandlePop;
                    // 숨은 탭의 모달이 닫혀도 지금 보이는 탭의 뒤로 가기는 바뀌지 않는다
                    return index != widget.currentIndex;
                  },
                  child: widget.children[index],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 이 위젯이 속한 탭이 지금 보이는 탭인지 알려준다
class TabScope extends InheritedWidget {
  const TabScope({
    super.key,
    required this.isActive,
    required this.untilActive,
    required super.child,
  });

  final bool isActive;

  /// 이 탭이 보일 때 끝난다. 로그아웃해 탭을 버리면 끝나지 않는다
  final Future<void> Function() untilActive;

  /// 탭 밖이면 true. 탭을 옮길 때마다 [context]를 다시 빌드한다
  static bool isActiveOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TabScope>()?.isActive ?? true;

  @override
  bool updateShouldNotify(TabScope oldWidget) => isActive != oldWidget.isActive;
}

/// 다른 탭으로 옮길 때마다 [onTabLeft]를 부른다. 탭은 버리지 않으므로 dispose가 불리지 않는다.
///
/// 다시 들어올 때 새로 불러올 Provider를 여기서 무효화한다. 숨은 화면이 watch하는 Provider는
/// 멈춰 있다가 돌아올 때 한 번만 다시 조회한다. 돌아온 뒤에 무효화하면, 떠나 있는 동안 바뀐
/// 것이 있을 때 두 번 조회한다
mixin TabLeaveMixin<T extends StatefulWidget> on State<T> {
  bool _wasActive = false;

  void onTabLeft();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isActive = TabScope.isActiveOf(context);
    if (_wasActive && !isActive) {
      // 빌드하는 중에는 Provider를 무효화할 수 없다
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) onTabLeft();
      });
    }
    _wasActive = isActive;
  }
}
