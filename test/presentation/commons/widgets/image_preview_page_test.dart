import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/widgets/image_preview_page.dart';

/// 1×1 투명 PNG
final _imageBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

void main() {
  testWidgets('라이트 모드에서도 검은 배경 위의 상태 표시줄 글자를 밝게 한다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        // 앱 루트처럼 라이트 테마에 맞춘 어두운 글자를 기본으로 둔다
        builder: (_, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: child!,
        ),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showImagePreviewPage(context, _imageBytes),
            child: const Text('열기'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();

    final style = SystemChrome.latestStyle;
    expect(style?.statusBarBrightness, Brightness.dark);
    expect(style?.statusBarIconBrightness, Brightness.light);
  });
}
