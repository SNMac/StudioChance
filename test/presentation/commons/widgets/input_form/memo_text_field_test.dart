import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/widgets/input_form/memo_text_field.dart';

void main() {
  testWidgets('글자 수는 입력 제한과 같이 이모지도 한 글자로 센다', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MemoTextField(
            placeholder: '메모',
            controller: controller,
            maxLength: 500,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '주차😀👨‍👩‍👧');
    await tester.pump();

    expect(find.text('4/500'), findsOneWidget);
  });
}
