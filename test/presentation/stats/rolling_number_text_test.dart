import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/stats/widgets/rolling_number_text.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_motion.dart';

void main() {
  Future<void> pumpNumber(WidgetTester tester, String text) =>
      tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => StatsMotion(
              context: context,
              animatesEntrance: false,
              child: Center(child: RollingNumberText(text)),
            ),
          ),
        ),
      );

  /// 지금 굴러가는 숫자들과 그 위치. 숫자마다 [Paragraph] 하나를 계속 쓰므로 같은 숫자가
  /// 같은 곳에 보이면 값이 같다
  List<(Object, Offset)> rollingDigits(WidgetTester tester) {
    final canvas = TestRecordingCanvas();
    tester
        .renderObject(find.byType(RollingNumberText))
        .paint(TestRecordingPaintingContext(canvas), Offset.zero);
    return [
      for (final RecordedInvocation(:invocation) in canvas.invocations)
        if (invocation.memberName == #drawParagraph)
          (
            invocation.positionalArguments[0] as Object,
            invocation.positionalArguments[1] as Offset,
          ),
      // 맨 먼저 그리는 것은 굴러가는 자리를 가린 최종 텍스트다
    ].skip(1).toList();
  }

  testWidgets('굴러가는 도중에 값이 바뀌면 보이던 위치에서 이어서 굴러간다', (tester) async {
    await pumpNumber(tester, '100');
    await pumpNumber(tester, '255');

    // 커질 때, 작아질 때, 일부 자리의 목표 숫자가 그대로일 때
    for (final next in ['377', '124', '154']) {
      await tester.pump(const Duration(milliseconds: 100));
      final before = rollingDigits(tester);
      expect(before, isNotEmpty);

      await pumpNumber(tester, next);
      expect(rollingDigits(tester), before, reason: '$next(으)로 바뀐 순간');

      await tester.pump(const Duration(milliseconds: 50));
      expect(rollingDigits(tester), isNot(before));
    }

    await tester.pumpAndSettle();
    expect(rollingDigits(tester), isEmpty);
    expect(find.text('154'), findsOneWidget);
  });

  testWidgets('굴러가던 자리의 목표 숫자가 그대로면 값이 반대로 바뀌어도 남은 만큼만 굴러간다', (tester) async {
    /// 일의 자리에 보이는 숫자들. 걸쳐 있으면 두 개다
    Set<Object> onesDigits() {
      final digits = rollingDigits(tester);
      final right = digits.map((digit) => digit.$2.dx).reduce(max);
      return {
        for (final (digit, offset) in digits)
          if (offset.dx == right) digit,
      };
    }

    // 일의 자리는 2에서 3으로 올라가는 중이다
    await pumpNumber(tester, '12');
    await pumpNumber(tester, '53');
    await tester.pump(const Duration(milliseconds: 200));
    final before = rollingDigits(tester);
    final passing = onesDigits();
    expect(passing, hasLength(2));

    await pumpNumber(tester, '43');
    expect(rollingDigits(tester), before);

    // 한 바퀴 돌면 2와 3이 아닌 숫자가 보인다
    while (rollingDigits(tester).isNotEmpty) {
      expect(passing, containsAll(onesDigits()));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('43'), findsOneWidget);
  });
}
