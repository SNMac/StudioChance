import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/extensions/text_style_extension.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_motion.dart';

/// 바뀐 자리의 숫자만 피커처럼 굴러가는 한 줄 텍스트. 예: "33,400,000원"
///
/// 레이아웃과 화면 낭독기에는 처음부터 최종 [text]를 쓰고 그리기만 바꾼다. 그래서 움직이는
/// 동안 폭이 흔들리지 않고 중간 값을 읽지 않는다. 어떤 숫자가 굴러가도 자리에 맞도록 고정 폭
/// 숫자를 쓴다. 글자 폭을 따로 잴 때는 [style]에도 고정 폭 숫자를 넣어야 한다.
class RollingNumberText extends StatefulWidget {
  const RollingNumberText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.textScaler,
    this.animatesEntrance = true,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextScaler? textScaler;

  /// 새로 나타날 때 0에서 굴릴지. [StatsMotion.animatesEntrance]도 true여야 굴린다
  final bool animatesEntrance;

  @override
  State<RollingNumberText> createState() => _RollingNumberTextState();
}

class _RollingNumberTextState extends State<RollingNumberText>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this);
  late final _animation = CurvedAnimation(
    parent: _controller,
    curve: statsMotionCurve,
  );
  List<_DigitRoll> _rolls = const [];

  @override
  void initState() {
    super.initState();
    if (widget.animatesEntrance && StatsMotion.read(context).animatesEntrance) {
      _rollFrom('');
    }
  }

  @override
  void didUpdateWidget(RollingNumberText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _rollFrom(oldWidget.text);
  }

  void _rollFrom(String previous) {
    _rolls = _rollsBetween(
      _placesOf(previous),
      widget.text,
      isIncreasing: _valueOf(widget.text) >= _valueOf(previous),
    );
    _controller
      ..duration = StatsMotion.read(context).duration
      ..forward(from: 0);
  }

  /// 지금 화면에 보이는 [text]의 자리들. 일의 자리부터 센다
  List<_Place> _placesOf(String text) {
    final rolling = {
      if (!_animation.isCompleted)
        for (final roll in _rolls) roll.index: roll,
    };
    final progress = _animation.value;
    return [
      for (var index = text.length - 1; index >= 0; index--)
        if (int.tryParse(text[index]) case final digit?)
          if (rolling[index] case final roll?)
            (
              digit: digit,
              position: roll.positionAt(progress),
              remaining: roll.steps * (1 - progress),
            )
          else
            (digit: digit, position: digit.toDouble(), remaining: 0),
    ];
  }

  @override
  void dispose() {
    _animation.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _RollingDigits(
      animation: _animation,
      rolls: _rolls,
      child: Text(
        widget.text,
        maxLines: 1,
        softWrap: false,
        textAlign: widget.textAlign,
        textScaler: widget.textScaler,
        style: (widget.style ?? const TextStyle()).tabularFigures,
      ),
    );
  }
}

/// 텍스트의 [index]번째 글자를 위치 [from]에서 [steps]칸 굴린다. 음수면 거꾸로 굴린다.
///
/// 위치는 보이는 숫자이고 소수는 다음 숫자로 넘어간 정도다. 예: 3.4는 3에서 4로 넘어가는 중
typedef _DigitRoll = ({int index, double from, double steps});

extension on _DigitRoll {
  double positionAt(double progress) => from + steps * progress;
}

/// 숫자 [digit]이 있는 자리. 굴러가는 중이면 [position]은 지금 보이는 위치이고 [remaining]은
/// [digit]까지 남은 칸이다. 멈춰 있으면 [digit]에 있고 남은 칸이 없다
typedef _Place = ({int digit, double position, double remaining});

/// 일의 자리부터 센 [previous]에서 [next]의 숫자로 굴릴 자리. [isIncreasing]이면 위로, 아니면
/// 아래로 굴린다. 숫자가 그대로인 자리는 굴러가던 중이었으면 가던 방향으로 남은 만큼만 굴린다.
/// 방향을 다시 정하면 거의 다 온 자리가 한 바퀴를 돈다
List<_DigitRoll> _rollsBetween(
  List<_Place> previous,
  String next, {
  required bool isIncreasing,
}) {
  final rolls = <_DigitRoll>[];
  // 자릿수가 달라도 같은 자리끼리 짝지어지도록 일의 자리부터 센다. 없던 자리는 0으로 본다
  var place = 0;
  for (var index = next.length - 1; index >= 0; index--) {
    final digit = int.tryParse(next[index]);
    if (digit == null) continue;
    final (digit: target, position: from, :remaining) = place < previous.length
        ? previous[place]
        : (digit: 0, position: 0.0, remaining: 0.0);
    place++;
    final steps = digit == target
        ? remaining
        : isIncreasing
        ? (digit - from) % 10
        : -((from - digit) % 10);
    if (steps == 0) continue;
    rolls.add((index: index, from: from, steps: steps));
  }
  return rolls;
}

int _valueOf(String text) =>
    int.tryParse(text.replaceAll(RegExp('[^0-9-]'), '')) ?? 0;

class _RollingDigits extends SingleChildRenderObjectWidget {
  const _RollingDigits({
    required this.animation,
    required this.rolls,
    required Text super.child,
  });

  final Animation<double> animation;
  final List<_DigitRoll> rolls;

  @override
  _RenderRollingDigits createRenderObject(BuildContext context) =>
      _RenderRollingDigits(animation, rolls);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderRollingDigits renderObject,
  ) => renderObject.rolls = rolls;
}

/// 멈춰 있을 때는 자식 텍스트를 그대로 그린다. 움직이는 동안에는 굴러가는 자리만 가리고
/// 그 위치에 숫자를 직접 그린다
class _RenderRollingDigits extends RenderProxyBox {
  _RenderRollingDigits(this._animation, this._rolls);

  final Animation<double> _animation;

  List<_DigitRoll> _rolls;
  set rolls(List<_DigitRoll> value) {
    if (identical(value, _rolls)) return;
    _rolls = value;
    markNeedsPaint();
  }

  /// 숫자마다 하나씩, 열 개. 글자 모양이 바뀌면 다시 만든다
  List<TextPainter> _digitPainters = const [];
  TextStyle? _digitStyle;
  TextScaler? _digitScaler;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _animation.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _animation.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _disposeDigitPainters();
    super.dispose();
  }

  void _disposeDigitPainters() {
    for (final painter in _digitPainters) {
      painter.dispose();
    }
    _digitPainters = const [];
  }

  void _updateDigitPainters(RenderParagraph paragraph) {
    final style = paragraph.text.style;
    final scaler = paragraph.textScaler;
    if (_digitPainters.isNotEmpty &&
        style == _digitStyle &&
        scaler == _digitScaler) {
      return;
    }
    _disposeDigitPainters();
    _digitStyle = style;
    _digitScaler = scaler;
    _digitPainters = [
      for (var digit = 0; digit < 10; digit++)
        TextPainter(
          text: TextSpan(text: '$digit', style: style),
          textDirection: paragraph.textDirection,
          textScaler: scaler,
          locale: paragraph.locale,
        )..layout(),
    ];
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_rolls.isEmpty || _animation.isCompleted) {
      super.paint(context, offset);
      return;
    }

    final paragraph = child! as RenderParagraph;
    _updateDigitPainters(paragraph);
    final bounds = offset & size;
    final slots = [
      for (final (:index, from: _, steps: _) in _rolls)
        _slotOf(paragraph, index).shift(offset),
    ];

    final still = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(bounds.inflate(size.height));
    slots.forEach(still.addRect);
    context.canvas
      ..save()
      ..clipPath(still);
    super.paint(context, offset);
    context.canvas
      ..restore()
      ..save()
      ..clipRect(
        Rect.fromLTRB(
          bounds.left - size.height,
          bounds.top,
          bounds.right + size.height,
          bounds.bottom,
        ),
      );
    for (final (i, roll) in _rolls.indexed) {
      final position = roll.positionAt(_animation.value);
      final digit = position.floor();
      final progress = position - digit;
      _paintDigit(context.canvas, digit, slots[i], -progress);
      if (progress > 0) {
        _paintDigit(context.canvas, digit + 1, slots[i], 1 - progress);
      }
    }
    context.canvas.restore();
  }

  /// [index]번째 글자의 자리. 세로로는 줄 전체다
  Rect _slotOf(RenderParagraph paragraph, int index) {
    final box = paragraph
        .getBoxesForSelection(
          TextSelection(baseOffset: index, extentOffset: index + 1),
        )
        .first;
    return Rect.fromLTRB(box.left, 0, box.right, size.height);
  }

  void _paintDigit(Canvas canvas, int digit, Rect slot, double lines) {
    _digitPainters[digit % 10].paint(
      canvas,
      Offset(slot.left, slot.top + slot.height * lines),
    );
  }
}
