import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// 링크를 실제로 여는 대신 주소를 모은다. 테스트가 끝나면 되돌린다
///
/// [opens]가 false면 열 수 있는 앱이 없는 기기다. 메일은 false를 돌려주고 인앱 브라우저는 예외를 던진다
List<String> stubUrlLauncher(WidgetTester tester, {bool opens = true}) {
  const urlLauncher = MethodChannel('plugins.flutter.io/url_launcher');
  final opened = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(urlLauncher, (call) async {
    if (call.method != 'launch') return null;
    final url = (call.arguments as Map)['url'] as String;
    if (!opens && url.startsWith('https:')) {
      throw PlatformException(code: 'ACTIVITY_NOT_FOUND');
    }
    if (opens) opened.add(url);
    return opens;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(urlLauncher, null));
  return opened;
}
