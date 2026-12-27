import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/home/widgets/notice_scaffold.dart';

void main() {
  Future<void> pumpNotice(WidgetTester tester, String? text) =>
      tester.pumpWidget(
        MaterialApp(
          home: NoticeScaffold(title: '입금 안내문', text: text),
        ),
      );

  testWidgets('복사 버튼을 누르면 안내문을 그대로 복사하고 알린다', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpNotice(tester, '안녕하세요.\n입금해 주세요.');

    await tester.tap(find.byIcon(CupertinoIcons.doc_on_doc));
    await tester.pump();

    expect(copied, '안녕하세요.\n입금해 주세요.');
    expect(find.text('복사했습니다'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('안내문을 불러오는 동안에는 공유하거나 복사할 수 없다', (tester) async {
    await pumpNotice(tester, null);

    expect(find.text('입금 안내문'), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.share), findsNothing);
    expect(find.byIcon(CupertinoIcons.doc_on_doc), findsNothing);
  });
}
