import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:material_ui/material_ui.dart';

/// 통계의 숫자와 그래프가 움직이는 속도. 함께 시작해 함께 멈추도록 같은 값을 쓴다
const Duration _duration = Duration(milliseconds: 800);
const Curve statsMotionCurve = Curves.easeOutCubic;

/// 아래에 있는 통계 숫자와 그래프를 어떻게 움직일지 정한다
class StatsMotion extends InheritedWidget {
  const StatsMotion._({
    required this.duration,
    required this.animatesEntrance,
    required super.child,
  });

  /// 기기에서 동작 줄이기를 켰으면 움직이지 않고 바로 바꾼다. iOS와 Android가 서로 다른
  /// 값으로 알려 준다
  factory StatsMotion({
    required BuildContext context,
    required bool animatesEntrance,
    required Widget child,
  }) {
    final isReduced =
        MediaQuery.reduceMotionOf(context) ||
        MediaQuery.disableAnimationsOf(context);
    return StatsMotion._(
      duration: isReduced ? Duration.zero : _duration,
      animatesEntrance: animatesEntrance,
      child: child,
    );
  }

  final Duration duration;

  /// 새로 나타나는 값을 0에서부터 움직일지. 탭에 다시 들어와 이전 통계를 보여줄 때는 이미
  /// 본 값이므로 움직이지 않는다
  final bool animatesEntrance;

  static StatsMotion of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StatsMotion>()!;

  /// 움직임을 시작하는 순간의 값만 필요할 때 쓴다. 바뀌어도 다시 그리지 않는다
  static StatsMotion read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StatsMotion>()!;

  @override
  bool updateShouldNotify(StatsMotion oldWidget) =>
      duration != oldWidget.duration ||
      animatesEntrance != oldWidget.animatesEntrance;
}

/// 막대의 길이가 바뀌면 바뀐 만큼 움직인다.
///
/// 막대를 순서가 아니라 [K]로 짝짓는다. 전에 없던 막대는 0에서 자란다
class AnimatedStatsBars<K> extends StatefulWidget {
  const AnimatedStatsBars({
    super.key,
    required this.lengths,
    required this.builder,
  });

  final Map<K, double> lengths;

  /// 움직이는 동안 프레임마다 그 순간의 길이로 부른다. 0에서 자라기 시작하는 막대는 아직
  /// 들어 있지 않을 수 있다
  final Widget Function(BuildContext context, Map<K, double> lengths) builder;

  @override
  State<AnimatedStatsBars<K>> createState() => _AnimatedStatsBarsState<K>();
}

class _AnimatedStatsBarsState<K> extends State<AnimatedStatsBars<K>> {
  late final Map<K, double>? _begin;

  /// 길이가 실제로 바뀔 때만 교체한다. Map은 내용이 같아도 다른 값으로 비교되어, 화면을
  /// 다시 그릴 때마다 새로 움직이기 시작한다
  late Map<K, double> _end;

  @override
  void initState() {
    super.initState();
    _begin = StatsMotion.read(context).animatesEntrance ? <K, double>{} : null;
    _end = widget.lengths;
  }

  @override
  void didUpdateWidget(AnimatedStatsBars<K> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!mapEquals(_end, widget.lengths)) _end = widget.lengths;
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<Map<K, double>>(
      tween: _LengthsTween<K>(begin: _begin, end: _end),
      duration: StatsMotion.of(context).duration,
      curve: statsMotionCurve,
      builder: (context, lengths, _) => widget.builder(context, lengths),
    );
  }
}

class _LengthsTween<K> extends Tween<Map<K, double>> {
  _LengthsTween({super.begin, super.end});

  @override
  Map<K, double> lerp(double t) => {
    for (final MapEntry(:key, :value) in end!.entries)
      key: lerpDouble(begin![key] ?? 0, value, t)!,
  };
}
