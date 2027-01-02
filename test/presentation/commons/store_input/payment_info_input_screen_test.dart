import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_creation_controller.dart';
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
    // 점포 생성·수정 화면이 열려 있는 동안처럼 폼 상태를 유지한다
    container.listen(storeUpdateControllerProvider(store), (_, _) {});
    container.listen(storeCreationControllerProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  /// 실제 앱처럼 점포 수정 화면 위에 입력 화면을 push한다. [storeToEdit]이 null이면 점포 생성 화면이다
  Future<void> openPaymentInfo(WidgetTester tester, Store? storeToEdit) async {
    final router = GoRouter(
      initialLocation: '/host',
      routes: [
        GoRoute(
          path: '/host',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () => SCRoute.storePaymentInfo.pushChild(
                context,
                extra: storeToEdit,
              ),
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
                  builder: (context, state) => PaymentInstructionScreen(
                    previewStoreToEdit: state.extra as Store?,
                  ),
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
    await openPaymentInfo(tester, store);
    expect(find.widgetWithText(TextField, '기존 안내'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, '기존 안내'), '새 안내');
    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();

    expect(find.text('입력 열기'), findsOneWidget);
    expect(savedNotes(), '새 안내');
  });

  testWidgets('입금 안내문을 열면 입력 중인 내용이 미리보기에 들어간다', (tester) async {
    await openPaymentInfo(tester, store);

    await tester.enterText(find.widgetWithText(TextField, '기존 안내'), '입력 중인 안내');
    await tester.tap(find.text('입금 안내문'));
    await tester.pumpAndSettle();

    final notice = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(notice.data, contains('\n\n입력 중인 안내\n\n예약자와'));
  });

  /// 은행과 안내를 고치고 미리보기를 열었다가 입력 화면으로 돌아온다
  Future<void> typeAndPreview(WidgetTester tester) async {
    await openPaymentInfo(tester, store);
    await tester.enterText(find.byType(TextField).first, '새은행');
    await tester.enterText(find.widgetWithText(TextField, '기존 안내'), '입력 중인 안내');
    await tester.tap(find.text('입금 안내문'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '입력 중인 안내'), findsOneWidget);
  }

  testWidgets('미리보기를 보고 돌아와 완료를 누르지 않고 나가면 입력을 버린다', (tester) async {
    final before = container.read(storeUpdateControllerProvider(store));
    await typeAndPreview(tester);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('입력 열기'), findsOneWidget);
    expect(container.read(storeUpdateControllerProvider(store)), before);
  });

  testWidgets('미리보기를 보고 돌아와 완료를 누르면 입력을 폼에 담는다', (tester) async {
    await typeAndPreview(tester);

    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();

    final form = container.read(storeUpdateControllerProvider(store));
    expect(form.bankName, '새은행');
    expect(form.paymentNotes, '입력 중인 안내');
  });

  testWidgets('새 점포를 만들 때도 입력이 미리보기에만 들어가고 폼에는 남지 않는다', (tester) async {
    final before = container.read(storeCreationControllerProvider);
    await openPaymentInfo(tester, null);

    await tester.enterText(find.byType(TextField).first, '새은행');
    await tester.tap(find.text('입금 안내문'));
    await tester.pumpAndSettle();

    final notice = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(notice.data, contains('새은행 {계좌번호} ({예금주})'));
    expect(container.read(storeCreationControllerProvider), before);
  });
}
