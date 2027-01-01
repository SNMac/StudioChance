import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/commons/store_input/store_edit_launcher.dart';
import 'package:studio_chance/router/app_router.dart';
import 'package:studio_chance/router/router_path.dart';

import '../../../helpers/fake_entities.dart';
import '../../../helpers/mocks.dart';

/// 예약 모달처럼 위에 시트를 열고, 시트를 닫으면서 점포 수정을 연다
class _Modal extends ConsumerStatefulWidget {
  const _Modal();

  @override
  ConsumerState<_Modal> createState() => _ModalState();
}

class _ModalState extends ConsumerState<_Modal> with StoreEditLauncher {
  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => TextButton(
        onPressed: () {
          Navigator.of(sheetContext).pop();
          openStoreEdit(fakeStore.id);
        },
        child: const Text('요금 설정'),
      ),
    ),
    child: const Text('예약 모달'),
  );
}

void main() {
  late MockStoreUseCase storeUseCase;

  setUp(() => storeUseCase = MockStoreUseCase());

  /// 홈 탭에서 모달과 그 위의 시트를 연다
  Future<void> openSheetOnModal(WidgetTester tester) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        tabsRoute([
          GoRoute(
            path: '/home',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (_) => const _Modal(),
                ),
                child: const Text('홈'),
              ),
            ),
          ),
        ]),
        GoRoute(
          path: SCRoute.storeEdit.path,
          builder: (_, _) => const Scaffold(body: Text('수정 화면')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeUseCaseProvider.overrideWith((ref) => storeUseCase)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('홈'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('예약 모달'));
    await tester.pumpAndSettle();
  }

  testWidgets('예약 모달 위의 시트를 닫으면서 바로 열 수 있다', (tester) async {
    when(() => storeUseCase.getStoreForEdit(fakeStore.id))
        .thenAnswer((_) async => right(fakeStore));
    await openSheetOnModal(tester);

    await tester.tap(find.text('요금 설정'));
    await tester.pumpAndSettle();

    expect(find.text('수정 화면'), findsOneWidget);
  });

  testWidgets('점포를 불러오는 동안 모달을 닫으면 열지 않는다', (tester) async {
    final loading = Completer<Either<Exception, Store>>();
    when(() => storeUseCase.getStoreForEdit(fakeStore.id))
        .thenAnswer((_) => loading.future);
    await openSheetOnModal(tester);
    await tester.tap(find.text('요금 설정'));
    await tester.pump(const Duration(milliseconds: 500));

    // 모달이 닫히는 애니메이션이 끝나기 전에 불러오기가 끝난다
    Navigator.of(tester.element(find.byType(_Modal))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    loading.complete(right(fakeStore));
    await tester.pumpAndSettle();

    expect(find.text('수정 화면'), findsNothing);
    expect(find.text('홈'), findsOneWidget);
  });
}
