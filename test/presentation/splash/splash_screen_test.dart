import 'dart:async';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/splash/screens/splash_screen.dart';
import 'package:studio_chance/router/app_router.dart';
import 'package:studio_chance/router/router_path.dart';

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
    await tester.pumpWidget(
      ProviderScope(
        overrides: [currentUserProvider.overrideWith((ref) async => null)],
        child: const MaterialApp(home: SplashScreen()),
      ),
    );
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

  group('사용자 정보를 읽지 못하면', () {
    const notice = '사용자 정보를 불러오지 못했습니다';
    final indicator = find.byType(CircularProgressIndicator);

    /// 사용자 정보를 읽을 때마다 실패할지
    late bool isFailing;

    /// 사용자 정보 읽기를 멈춰 둔다
    Completer<void>? gate;

    setUp(() {
      isFailing = true;
      gate = null;
    });

    /// 로그인하지 않은 사람이 앱을 켠다. 자동 재시도는 앱처럼 켜져 있다
    Future<String Function()> openApp(WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProvider.overrideWith((ref) async {
              await gate?.future;
              if (isFailing) throw UserNetworkException(message: '오프라인');
              return null;
            }),
          ],
          child: Consumer(
            builder: (_, ref, _) =>
                MaterialApp.router(routerConfig: ref.watch(goRouterProvider)),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final router = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      ).read(goRouterProvider);
      return () => router.state.uri.path;
    }

    testWidgets('바로 알리고, 재시도가 모두 끝난 뒤에도 다시 시도해 들어갈 수 있다', (tester) async {
      final location = await openApp(tester);
      expect(find.text(notice), findsOneWidget);

      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.text(notice), findsOneWidget);

      isFailing = false;
      await tester.tap(find.text('다시 시도'));
      await tester.pumpAndSettle();
      expect(location(), SCRoute.signIn.path);
    });

    testWidgets('자동으로 재시도해 읽으면 누르지 않아도 들어간다', (tester) async {
      final location = await openApp(tester);

      isFailing = false;
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(location(), SCRoute.signIn.path);
    });

    testWidgets('다시 시도하는 동안 로딩을 보여주고, 또 실패하면 다시 알린다', (tester) async {
      await openApp(tester);
      final loading = gate = Completer();

      await tester.tap(find.text('다시 시도'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(indicator, findsOneWidget);
      expect(find.text(notice), findsNothing);

      loading.complete();
      await tester.pump();
      await tester.pump();
      expect(indicator, findsNothing);
      expect(find.text(notice), findsOneWidget);
    });
  });
}
