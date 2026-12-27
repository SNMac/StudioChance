import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/extensions/context_route.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/tab_stack.dart';
import 'package:studio_chance/router/app_router.dart';

/// 누른 횟수와 입력란을 가진 탭. 떠난 횟수를 센다
class _Tab extends StatefulWidget {
  const _Tab(this.name);

  final String name;

  @override
  State<_Tab> createState() => _TabState();
}

class _TabState extends State<_Tab> with TabLeaveMixin {
  int count = 0;
  int leaveCount = 0;

  @override
  void onTabLeft() => leaveCount++;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        TextButton(
          onPressed: () => setState(() => count++),
          child: Text('${widget.name} $count'),
        ),
        const TextField(),
      ],
    ),
  );
}

void main() {
  late GoRouter router;

  Future<void> pumpTabs(WidgetTester tester) async {
    router = GoRouter(
      initialLocation: '/a',
      routes: [
        tabsRoute([
          for (final name in ['a', 'b'])
            GoRoute(
              path: '/$name',
              builder: (_, _) => _Tab(name),
              routes: [
                GoRoute(
                  path: 'child',
                  builder: (_, _) => Scaffold(body: Text('$name 하위')),
                ),
              ],
            ),
        ]),
        GoRoute(
          path: '/sign-in',
          builder: (_, _) => const Scaffold(body: Text('로그인')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  Future<void> go(WidgetTester tester, String location) async {
    router.go(location);
    await tester.pumpAndSettle();
  }

  /// 숨은 탭까지 찾는다
  _TabState stateOf(WidgetTester tester, String name) => tester.state(
    find.byWidgetPredicate(
      (widget) => widget is _Tab && widget.name == name,
      skipOffstage: false,
    ),
  );

  testWidgets('다른 탭에 다녀와도 화면이 그대로 남는다', (tester) async {
    await pumpTabs(tester);
    await tester.tap(find.text('a 0'));
    await tester.enterText(find.byType(TextField), '입력');
    await tester.pumpAndSettle();

    await go(tester, '/b');
    expect(find.text('b 0'), findsOneWidget);
    expect(find.text('a 1'), findsNothing);

    await go(tester, '/a');
    expect(find.text('a 1'), findsOneWidget);
    expect(find.text('입력'), findsOneWidget);
  });

  testWidgets('열어 보지 않은 탭은 만들지 않는다', (tester) async {
    await pumpTabs(tester);

    expect(find.byType(_Tab, skipOffstage: false), findsOneWidget);
  });

  testWidgets('탭 밖으로 나가면 탭을 모두 버린다 (로그아웃)', (tester) async {
    await pumpTabs(tester);
    await tester.tap(find.text('a 0'));
    await go(tester, '/b');

    await go(tester, '/sign-in');
    expect(find.byType(_Tab, skipOffstage: false), findsNothing);

    await go(tester, '/a');
    expect(find.text('a 0'), findsOneWidget);
    expect(find.byType(_Tab, skipOffstage: false), findsOneWidget);
  });

  testWidgets('다른 탭으로 옮길 때마다 알리고, 하위 화면을 열 때는 알리지 않는다', (tester) async {
    await pumpTabs(tester);

    router.push('/a/child');
    await tester.pumpAndSettle();
    expect(find.text('a 하위'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(stateOf(tester, 'a').leaveCount, 0);

    for (var i = 1; i <= 2; i++) {
      await go(tester, '/b');
      expect(stateOf(tester, 'a').leaveCount, i);
      await go(tester, '/a');
      expect(stateOf(tester, 'a').leaveCount, i);
    }
  });

  testWidgets('탭을 옮기면 입력란의 포커스를 놓아 키보드를 내린다', (tester) async {
    await pumpTabs(tester);
    await go(tester, '/b');
    await go(tester, '/a');
    await tester.showKeyboard(find.byType(TextField));
    expect(tester.testTextInput.isVisible, isTrue);

    await go(tester, '/b');

    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('숨은 탭이 띄운 확인 창은 보고 있는 탭 위에 뜬다', (tester) async {
    await pumpTabs(tester);
    final hidden = stateOf(tester, 'a').context;
    await go(tester, '/b');

    showCustomAlertDialog(context: hidden, title: '실패', showCancel: false);
    await tester.pumpAndSettle();
    expect(find.text('실패'), findsOneWidget);

    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(find.text('실패'), findsNothing);
    expect(find.text('b 0'), findsOneWidget);
  });

  testWidgets('확인 창이나 하위 화면이 덮으면 맨 위 화면이 아니다', (tester) async {
    await pumpTabs(tester);
    final context = stateOf(tester, 'a').context;
    expect(context.isCurrentScreen, isTrue);

    showCustomAlertDialog(context: context, title: '확인할까요?');
    await tester.pumpAndSettle();
    expect(context.isCurrentScreen, isFalse);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(context.isCurrentScreen, isTrue);

    router.push('/a/child');
    await tester.pumpAndSettle();
    expect(context.isCurrentScreen, isFalse);
  });

  testWidgets('숨은 탭의 화면은 자기 탭이 보이지 않음을 안다', (tester) async {
    await pumpTabs(tester);
    final context = stateOf(tester, 'a').context;
    expect(context.isInVisibleTab, isTrue);

    await go(tester, '/b');

    expect(context.mounted, isTrue);
    expect(context.isInVisibleTab, isFalse);
  });

  testWidgets('그 탭에서 읽어야 하는 안내는 탭으로 돌아왔을 때 띄운다', (tester) async {
    await pumpTabs(tester);
    final hidden = stateOf(tester, 'a').context;
    await go(tester, '/b');

    showCustomAlertDialog(context: hidden, title: '안내', waitsForTab: true);
    await tester.pumpAndSettle();
    expect(find.text('안내'), findsNothing);

    await go(tester, '/a');
    expect(find.text('안내'), findsOneWidget);
  });

  group('Android 뒤로 가기', () {
    /// 앱이 뒤로 가기를 처리하겠다고 마지막으로 알린 값. false면 시스템이 앱을 내린다
    late bool? handlesBack;

    Future<void> pumpTabsWithBack(WidgetTester tester) async {
      handlesBack = null;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
            handlesBack = call.arguments as bool;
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
      await pumpTabs(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }

    void openSheet(WidgetTester tester, String tab) =>
        showModalBottomSheet<void>(
          context: stateOf(tester, tab).context,
          builder: (_) => Text('$tab 모달'),
        );

    testWidgets('모달을 연 탭으로 돌아오면 앱이 처리해 모달을 닫는다', (tester) async {
      await pumpTabsWithBack(tester);
      openSheet(tester, 'a');
      await tester.pumpAndSettle();
      expect(handlesBack, isTrue);

      await go(tester, '/b');
      expect(handlesBack, isFalse);
      await go(tester, '/a');
      expect(handlesBack, isTrue);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('a 모달'), findsNothing);
      expect(handlesBack, isFalse);
    });

    testWidgets('숨은 탭의 모달이 닫혀도 보고 있는 하위 화면에서 앱이 처리한다', (tester) async {
      await pumpTabsWithBack(tester);
      openSheet(tester, 'a');
      await tester.pumpAndSettle();
      await go(tester, '/b');
      router.push('/b/child');
      await tester.pumpAndSettle();
      expect(handlesBack, isTrue);

      Navigator.of(stateOf(tester, 'a').context).pop();
      await tester.pumpAndSettle();

      expect(handlesBack, isTrue);
    });
  });
}
