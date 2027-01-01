import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/invite_code/controllers/invite_code_verification_controller.dart';
import 'package:studio_chance/presentation/commons/invite_code/screens/invite_code_input_screen.dart';

void main() {
  for (final pasted in ['AB C-DEF', ' abcdef ', 'ABCDEF1']) {
    testWidgets("'$pasted'를 붙여넣으면 앞의 6자를 코드로 쓴다", (tester) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: InviteCodeInputScreen())),
      );
      await tester.enterText(find.byType(TextField), pasted);
      await tester.pump();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(InviteCodeInputScreen)),
      );
      expect(
        container.read(inviteCodeVerificationControllerProvider).inviteCode,
        'ABCDEF',
      );
      expect(find.text('ABCDEF'), findsOneWidget);
    });
  }
}
