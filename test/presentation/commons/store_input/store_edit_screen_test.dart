import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/commons/store_input/screens/store_form_screen.dart';
import 'package:studio_chance/presentation/commons/store_input/widgets/price_setting_input_form.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/router/router_path.dart';

import '../../../helpers/fake_entities.dart';
import '../../../helpers/mocks.dart';

// fakeStore의 공간은 이름이 비어 있어 저장 버튼이 활성화되지 않는다
final opened = fakeStore.copyWith(
  spaceOptions: [fakeStore.spaceOptions.first.copyWith(name: '기본 공간')],
);

void main() {
  late MockStoreUseCase mockStoreUseCase;
  bool? editResult;

  setUpAll(() {
    registerFallbackValue(fakeStore);
    registerFallbackValue(StoreColor.red);
  });

  setUp(() {
    mockStoreUseCase = MockStoreUseCase();
    editResult = null;
  });

  /// 실제 앱처럼 다른 화면 위에 `/store-edit`를 push하고 결과를 기록한다
  Future<void> openEditScreen(WidgetTester tester, {Store? store}) async {
    final router = GoRouter(
      initialLocation: '/host',
      routes: [
        GoRoute(
          path: '/host',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  editResult = await pushStoreEdit(context, store ?? opened),
              child: const Text('수정 열기'),
            ),
          ),
        ),
        GoRoute(
          path: SCRoute.storeEdit.path,
          builder: (context, state) {
            final args = state.extra! as StoreEditArgs;
            return StoreFormScreen(storeToEdit: args.store);
          },
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeUseCaseProvider.overrideWith((ref) => mockStoreUseCase),
          currentUserProvider.overrideWith((ref) async => fakeUser),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.tap(find.text('수정 열기'));
    await tester.pumpAndSettle();
  }

  void stubUpdate(Either<Exception, void> result) {
    when(
      () => mockStoreUseCase.updateStore(
        original: any(named: 'original'),
        store: any(named: 'store'),
      ),
    ).thenAnswer((_) async => result);
  }

  testWidgets('저장에 성공하면 수정 화면을 닫고 저장했다고 알린다', (tester) async {
    stubUpdate(right(null));
    await openEditScreen(tester);

    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();

    expect(find.text('수정 열기'), findsOneWidget);
    expect(editResult, isTrue);
  });

  testWidgets('저장하는 동안 완료를 다시 눌러도 한 번만 저장하고, 뒤로 가기로 닫히지 않는다', (tester) async {
    final saving = Completer<Either<Exception, void>>();
    when(
      () => mockStoreUseCase.updateStore(
        original: any(named: 'original'),
        store: any(named: 'store'),
      ),
    ).thenAnswer((_) => saving.future);
    await openEditScreen(tester);
    await tester.tap(find.text('완료'));
    await tester.tap(find.text('완료'));
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('점포 수정을 취소할까요?'), findsNothing);
    saving.complete(right(null));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(editResult, isTrue);
    verify(
      () => mockStoreUseCase.updateStore(
        original: any(named: 'original'),
        store: any(named: 'store'),
      ),
    ).called(1);
  });

  /// 알림을 누른 것처럼 다른 화면으로 옮긴다
  Future<void> leaveByNotification(WidgetTester tester) async {
    GoRouter.of(tester.element(find.byType(StoreFormScreen))).go('/host');
    await tester.pumpAndSettle();
    expect(find.byType(StoreFormScreen), findsNothing);
  }

  testWidgets('저장하는 동안 알림을 눌러 화면을 떠나도 오류 없이 저장을 마친다', (tester) async {
    final saving = Completer<Either<Exception, void>>();
    when(
      () => mockStoreUseCase.updateStore(
        original: any(named: 'original'),
        store: any(named: 'store'),
      ),
    ).thenAnswer((_) => saving.future);
    await openEditScreen(tester);
    await tester.tap(find.text('완료'));
    await tester.pump();

    await leaveByNotification(tester);
    saving.complete(right(null));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('충돌 뒤 최신 점포를 다시 읽는 동안 화면을 떠나도 오류가 나지 않는다', (tester) async {
    stubUpdate(left(StoreUpdateConflictException(message: '충돌')));
    final reading = Completer<Either<Exception, Store>>();
    when(() => mockStoreUseCase.getStoreForEdit(opened.id))
        .thenAnswer((_) => reading.future);
    await openEditScreen(tester);
    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('확인'));
    await tester.pump(const Duration(seconds: 1));

    await leaveByNotification(tester);
    reading.complete(right(opened));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('뒤로 가기 확인 후 닫으면 저장하지 않았다고 알린다', (tester) async {
    await openEditScreen(tester);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    await navigator.maybePop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();

    expect(find.text('수정 열기'), findsOneWidget);
    expect(editResult, isFalse);
  });

  testWidgets('다른 관리자가 먼저 저장했으면 확인 후 최신 값으로 폼을 다시 채운다', (tester) async {
    stubUpdate(left(StoreUpdateConflictException(message: '충돌')));
    final latest = opened.copyWith(name: '다른 관리자가 바꾼 이름');
    when(() => mockStoreUseCase.getStoreForEdit(opened.id))
        .thenAnswer((_) async => right<Exception, Store>(latest));
    await openEditScreen(tester);

    await tester.enterText(find.widgetWithText(TextField, opened.name), '내 이름');
    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, '다른 관리자가 바꾼 이름'), findsOneWidget);
    expect(find.widgetWithText(TextField, '내 이름'), findsNothing);
    // 화면은 그대로 남아 사용자가 다시 고칠 수 있다
    expect(find.text('수정 열기'), findsNothing);
  });

  /// 이름이 '공간 1'부터 [count]까지인 점포. 공간마다 요금표가 하나씩 있다
  Store storeWithSpaces(int count) => fakeStore.copyWith(
    spaceOptions: [
      for (var i = 1; i <= count; i++)
        fakeStore.spaceOptions.first.copyWith(id: 'space-$i', name: '공간 $i'),
    ],
  );

  /// [spaceName] 공간의 헤더에 있는 복사 버튼
  Finder copyButtonOf(String spaceName) => find.descendant(
    of: find
        .ancestor(
          of: find.widgetWithText(TextField, spaceName),
          matching: find.byType(Row),
        )
        .first,
    matching: find.byIcon(CupertinoIcons.doc_on_doc),
  );

  testWidgets('마지막이 아닌 공간을 복사하면 복사본을 펼친다', (tester) async {
    await openEditScreen(tester, store: storeWithSpaces(2));
    expect(find.byType(PriceSettingInputForm), findsNWidgets(2));

    await tester.ensureVisible(copyButtonOf('공간 1'));
    await tester.tap(copyButtonOf('공간 1'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, '공간 1 (복사)'), findsOneWidget);
    expect(find.byType(PriceSettingInputForm), findsNWidgets(3));
  });

  testWidgets('이름이 입력 제한까지 찬 공간을 복사해도 제한을 넘지 않는다', (tester) async {
    // 여러 코드 단위로 된 이모지가 잘리는 자리에 있어도 글자 단위로 자른다
    const kept = '스튜디오찬스수원영통점지하일👨‍👩‍👧';
    const name = '$kept연습실가나';
    expect(name.characters, hasLength(maxSpaceNameCharCount));
    await openEditScreen(
      tester,
      store: fakeStore.copyWith(
        spaceOptions: [fakeStore.spaceOptions.first.copyWith(name: name)],
      ),
    );

    await tester.ensureVisible(copyButtonOf(name));
    await tester.tap(copyButtonOf(name));
    await tester.pumpAndSettle();

    const copied = '$kept (복사)';
    expect(copied.characters, hasLength(maxSpaceNameCharCount));
    expect(find.widgetWithText(TextField, copied), findsOneWidget);
  });

  testWidgets('공간이 5개가 되면 더 복사할 수 없다', (tester) async {
    await openEditScreen(tester, store: storeWithSpaces(4));

    await tester.ensureVisible(copyButtonOf('공간 1'));
    await tester.tap(copyButtonOf('공간 1'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, '공간 1 (복사)'), findsOneWidget);
    expect(copyButtonOf('공간 1'), findsNothing);
  });

  testWidgets('충돌 안내를 바깥을 눌러 닫아도 최신 점포로 다시 채운다', (tester) async {
    stubUpdate(left(StoreUpdateConflictException(message: '동시 수정')));
    when(() => mockStoreUseCase.getStoreForEdit(opened.id))
        .thenAnswer((_) async => right(opened.copyWith(name: '최신 점포')));
    await openEditScreen(tester);
    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, '최신 점포'), findsOneWidget);
  });
}
