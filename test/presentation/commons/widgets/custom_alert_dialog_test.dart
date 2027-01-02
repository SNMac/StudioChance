import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';

/// 테스트의 기본 플랫폼은 Android라 바깥을 누르거나 뒤로 가기로 닫힌다
void main() {
  late GoRouter router;
  late List<String> calls;

  Future<void> openDialog(
    WidgetTester tester, {
    required bool showCancel,
  }) async {
    calls = [];
    router = GoRouter(
      initialLocation: '/host/child',
      routes: [
        GoRoute(
          path: '/host',
          builder: (_, _) => const Scaffold(body: Text('아래 화면')),
          routes: [
            GoRoute(
              path: 'child',
              builder: (context, _) => Scaffold(
                body: TextButton(
                  onPressed: () => showCustomAlertDialog(
                    context: context,
                    title: '안내',
                    showCancel: showCancel,
                    onConfirmBeforePop: () => calls.add('before'),
                    onConfirmAfterPop: () => calls.add('after'),
                  ),
                  child: const Text('열기'),
                ),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    expect(find.text('안내'), findsOneWidget);
  }

  final dismissals = <String, Future<void> Function(WidgetTester)>{
    '바깥을 눌러': (tester) => tester.tapAt(const Offset(5, 5)),
    '뒤로 가기로': (tester) => tester.binding.handlePopRoute(),
  };

  for (final MapEntry(key: how, value: dismiss) in dismissals.entries) {
    testWidgets('취소 없는 창은 $how 닫아도 확인한 것으로 한 번 처리한다', (tester) async {
      await openDialog(tester, showCancel: false);

      await dismiss(tester);
      await tester.pumpAndSettle();

      expect(find.text('안내'), findsNothing);
      expect(calls, ['before', 'after']);
    });

    testWidgets('취소 있는 창은 $how 닫으면 취소한 것이다', (tester) async {
      await openDialog(tester, showCancel: true);

      await dismiss(tester);
      await tester.pumpAndSettle();

      expect(find.text('안내'), findsNothing);
      expect(calls, isEmpty);
    });
  }

  for (final showCancel in [true, false]) {
    testWidgets('확인을 누르면 한 번만 처리한다 (취소 ${showCancel ? '있음' : '없음'})', (
      tester,
    ) async {
      await openDialog(tester, showCancel: showCancel);

      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();

      expect(find.text('안내'), findsNothing);
      expect(calls, ['before', 'after']);
    });
  }

  testWidgets('알림을 눌러 아래 화면과 함께 닫히면 확인한 것이 아니다', (tester) async {
    await openDialog(tester, showCancel: false);

    router.go('/host');
    await tester.pumpAndSettle();

    expect(find.text('안내'), findsNothing);
    expect(find.text('아래 화면'), findsOneWidget);
    expect(calls, isEmpty);
  });
}
