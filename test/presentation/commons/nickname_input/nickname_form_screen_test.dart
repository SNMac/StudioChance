import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/nickname_input/screens/nickname_form_screen.dart';

void main() {
  testWidgets('공백과 특수문자가 섞인 긴 글을 붙여넣으면 허용하는 글자만으로 10자를 채운다', (tester) async {
    String? submitted;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: NicknameFormScreen(
            onComplete: (nickname) async => submitted = nickname,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Studio Chance! 1');
    await tester.pump();
    await tester.tap(find.text('완료'));

    expect(submitted, 'StudioChan');
  });
}
