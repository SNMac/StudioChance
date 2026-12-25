import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_update_controller.dart';
import 'package:studio_chance/presentation/commons/store_input/screens/payment_info_input_screen.dart';
import 'package:studio_chance/presentation/home/screens/payment_instruction_screen.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/router/router_path.dart';

import '../../../helpers/fake_entities.dart';
import '../../../helpers/mocks.dart';

void main() {
  final store = fakeStore.copyWith(paymentNotes: '기존 안내');
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [
        storeUseCaseProvider.overrideWith((ref) => MockStoreUseCase()),
        currentUserProvider.overrideWith((ref) async => fakeUser),
      ],
    );
    // 점포 수정 화면이 열려 있는 동안처럼 폼 상태를 유지한다
    container.listen(storeUpdateControllerProvider(store), (_, _) {});
  });

  tearDown(() => container.dispose());

  /// 실제 앱처럼 점포 수정 화면 위에 입력 화면을 push한다
  Future<void> openPaymentInfo(WidgetTester tester) async {
    final router = GoRouter(
      initialLocation: '/host',
      routes: [
        GoRoute(
          path: '/host',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  SCRoute.storePaymentInfo.pushChild(context, extra: store),
              child: const Text('입력 열기'),
            ),
          ),
          routes: [
            GoRoute(
              path: SCRoute.storePaymentInfo.path,
              builder: (context, state) => const PaymentInfoInputScreen(),
              routes: [
                GoRoute(
                  path: SCRoute.paymentInstruction.path,
                  builder: (context, state) =>
                      PaymentInstructionScreen(previewStoreToEdit: store),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.tap(find.text('입력 열기'));
    await tester.pumpAndSettle();
  }

  String savedNotes() =>
      container.read(storeUpdateControllerProvider(store)).paymentNotes;

  testWidgets('저장된 내용을 불러오고 완료를 누르면 고친 내용을 폼에 담는다', (tester) async {
    await openPaymentInfo(tester);
    expect(find.widgetWithText(TextField, '기존 안내'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, '기존 안내'), '새 안내');
    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();

    expect(find.text('입력 열기'), findsOneWidget);
    expect(savedNotes(), '새 안내');
  });

  testWidgets('입금 안내문을 열면 입력 중인 내용이 미리보기에 들어간다', (tester) async {
    await openPaymentInfo(tester);

    await tester.enterText(find.widgetWithText(TextField, '기존 안내'), '입력 중인 안내');
    await tester.tap(find.text('입금 안내문'));
    await tester.pumpAndSettle();

    final notice = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(notice.data, contains('\n\n입력 중인 안내\n\n예약자와'));
  });
}
