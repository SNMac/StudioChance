import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/widgets/input_form/body_text_field.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_text_field.dart';

void main() {
  // 추천 단어를 끄면 천지인으로 한글을 쓸 수 없는데 기기에서만 드러나므로 설정값을 직접 검증한다
  final controller = TextEditingController();
  tearDownAll(controller.dispose);

  final fields = <Widget>[
    BodyTextField(placeholder: '닉네임', controller: controller, maxLines: 1),
    TitleTextField(title: '점포명', controller: controller),
  ];
  for (final field in fields) {
    testWidgets('${field.runtimeType}는 키보드의 추천 단어를 끄지 않는다', (tester) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: field)));

      final input = tester.widget<EditableText>(find.byType(EditableText));
      expect(input.enableSuggestions, isTrue);
    });
  }
}
