import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/router/app_router.dart';

import '../helpers/fake_crash_context.dart';

void main() {
  late GoRouter router;
  late FakeCrashContext crashContext;

  Future<void> pumpApp(WidgetTester tester) async {
    Widget screen(BuildContext _, GoRouterState _) => const Scaffold();
    router = GoRouter(
      initialLocation: '/home',
      routes: [
        tabsRoute([
          GoRoute(path: '/home', builder: screen),
          GoRoute(
            path: '/my-page',
            builder: screen,
            routes: [
              GoRoute(
                path: 'store/:storeId',
                builder: screen,
                routes: [GoRoute(path: 'member/:uid', builder: screen)],
              ),
            ],
          ),
        ]),
        GoRoute(path: '/store-edit', builder: screen),
      ],
    );
    addTearDown(router.dispose);
    crashContext = FakeCrashContext();
    logScreenChanges(router, crashContext);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  testWidgets('탭을 옮기거나 화면을 열고 닫을 때마다 보이는 화면을 남긴다', (tester) async {
    await pumpApp(tester);

    router.go('/my-page');
    await tester.pumpAndSettle();
    router.push('/store-edit');
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();

    expect(crashContext.logs, [
      '화면 /home',
      '화면 /my-page',
      '화면 /store-edit',
      '화면 /my-page',
    ]);
    expect(crashContext.keys['screen'], '/my-page');
  });

  testWidgets('주소에 든 점포 ID와 uid는 남기지 않는다', (tester) async {
    await pumpApp(tester);

    router.go('/my-page/store/store-1');
    await tester.pumpAndSettle();
    router.push('/my-page/store/store-1/member/user-1');
    await tester.pumpAndSettle();

    expect(crashContext.logs.skip(1), [
      '화면 /my-page/store/:storeId',
      '화면 /my-page/store/:storeId/member/:uid',
    ]);
  });

  testWidgets('화면이 그대로면 다시 남기지 않는다', (tester) async {
    await pumpApp(tester);

    // 라우트에 적은 경로가 같으면 같은 화면으로 본다
    router.go('/my-page/store/store-1');
    await tester.pumpAndSettle();
    router.go('/my-page/store/store-2');
    await tester.pumpAndSettle();

    expect(router.state.pathParameters['storeId'], 'store-2');
    expect(crashContext.logs, ['화면 /home', '화면 /my-page/store/:storeId']);
  });
}
