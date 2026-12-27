import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/extensions/string_extension.dart';
import 'package:studio_chance/presentation/commons/widgets/app_text.dart';

void main() {
  Future<void> pumpText(WidgetTester tester, String text) =>
      tester.pumpWidget(MaterialApp(home: Scaffold(body: AppText(text))));

  testWidgets('단어 중간에서 줄바꿈되지 않는 글로 그린다', (tester) async {
    await pumpText(tester, '예약을 삭제할까요');

    final drawn = tester.widget<RichText>(find.byType(RichText));
    expect(drawn.text.toPlainText(), '예약을 삭제할까요'.insertZwj());
  });

  testWidgets('자간이 있어도 글자 사이가 Text보다 벌어지지 않는다', (tester) async {
    const style = TextStyle(fontSize: 12, letterSpacing: 0.5);
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            Text('예약을 삭제할까요', style: style),
            AppText('예약을 삭제할까요', style: style),
          ],
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(AppText)).width,
      tester.getSize(find.byType(Text).first).width,
    );
  });

  testWidgets('원문으로 한 번만 찾을 수 있다', (tester) async {
    for (final text in ['예약을 삭제할까요', 'Studio Chance']) {
      await pumpText(tester, text);

      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('스크린 리더는 원문을 읽는다', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpText(tester, '예약을 삭제할까요');

    expect(find.bySemanticsLabel('예약을 삭제할까요'), findsOneWidget);
    semantics.dispose();
  });
}
