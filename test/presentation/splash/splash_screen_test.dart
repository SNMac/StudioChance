import 'dart:async';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/splash/screens/splash_screen.dart';

void main() {
  late Completer<ByteData?> logo;

  /// 로고를 [logo]가 끝날 때까지 읽지 못하게 하고, 앱을 막 켠 상태에서 스플래시를 연다
  Future<RendererBinding> openSplash(WidgetTester tester) async {
    logo = Completer();
    svg.cache.clear();
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (_) => logo.future,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'flutter/assets',
        null,
      ),
    );
    final binding = RendererBinding.instance..resetFirstFrameSent();
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    return binding;
  }

  // OS 실행 화면은 앱의 첫 프레임이 나올 때 걷힌다. 로고 없이 나오면 로고가 깜빡인다
  testWidgets('로고가 준비된 뒤에 첫 프레임을 내보낸다', (tester) async {
    final binding = await openSplash(tester);
    expect(binding.sendFramesToEngine, isFalse);

    final bytes = File('assets/images/logos/app_logo.svg').readAsBytesSync();
    logo.complete(ByteData.sublistView(bytes));
    await tester.pump();

    expect(binding.sendFramesToEngine, isTrue);
  });

  testWidgets('로고를 읽지 못해도 첫 프레임을 내보낸다', (tester) async {
    final binding = await openSplash(tester);

    logo.complete(null);
    await tester.pump();

    expect(binding.sendFramesToEngine, isTrue);
  });
}
