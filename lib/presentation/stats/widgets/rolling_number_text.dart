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
    _rolls = _rollsBetween(previous, widget.text);
    _controller
      ..duration = StatsMotion.read(context).duration
      ..forward(from: 0);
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

/// 텍스트의 [index]번째 글자를 숫자 [from]에서 [steps]칸 굴린다. 음수면 거꾸로 굴린다
typedef _DigitRoll = ({int index, int from, int steps});

/// [previous]에서 [next]로 바뀔 때 굴릴 자리. 값이 커지면 위로, 작아지면 아래로 굴린다
List<_DigitRoll> _rollsBetween(String previous, String next) {
  final previousDigits = [
    for (final char in previous.split('').reversed) ?int.tryParse(char),
  ];
  final isIncreasing = _valueOf(next) >= _valueOf(previous);

  final rolls = <_DigitRoll>[];
  // 자릿수가 달라도 같은 자리끼리 짝지어지도록 일의 자리부터 센다. 없던 자리는 0으로 본다
  var place = 0;
  for (var index = next.length - 1; index >= 0; index--) {
    final digit = int.tryParse(next[index]);
    if (digit == null) continue;
    final from = place < previousDigits.length ? previousDigits[place] : 0;
    place++;
    if (digit == from) continue;
    rolls.add((
      index: index,
      from: from,
      steps: isIncreasing ? (digit - from) % 10 : -((from - digit) % 10),
    ));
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
      final position = roll.from + roll.steps * _animation.value;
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
