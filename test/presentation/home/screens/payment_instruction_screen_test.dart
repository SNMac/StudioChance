import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/home/screens/payment_instruction_screen.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';

import '../../../helpers/fake_entities.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockStoreUseCase mockStoreUseCase;

  setUp(() => mockStoreUseCase = MockStoreUseCase());

  Future<String> openInstruction(WidgetTester tester, Store store) async {
    when(() => mockStoreUseCase.getStore(any()))
        .thenAnswer((_) async => right(store));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeUseCaseProvider.overrideWith((ref) => mockStoreUseCase),
        ],
        child: MaterialApp(
          home: PaymentInstructionScreen(reservation: fakeReservation),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return tester.widget<SelectableText>(find.byType(SelectableText)).data!;
  }

  final store = fakeStore.copyWith(
    bankName: '찬스은행',
    bankAccountNumber: '1234',
    bankAccountHolder: '홍길동',
  );
  const account = '✔ 입금 계좌: 찬스은행 1234 (홍길동)';

  testWidgets('직접 쓴 내용을 입금 계좌 아래에 빈 줄로 띄워 그대로 넣는다', (tester) async {
    const notes = '✔ 이 안내문을 받으신 후 3시간 안에 입금해 주세요.\n✔ 환불은 이용 3일 전까지 가능합니다.';

    final text = await openInstruction(
      tester,
      store.copyWith(paymentNotes: notes),
    );

    expect(text, contains('$account\n\n$notes\n\n예약자와'));
  });

  testWidgets('직접 쓴 내용이 없으면 빈 자리를 남기지 않는다', (tester) async {
    final text = await openInstruction(tester, store);

    expect(text, contains('$account\n\n예약자와'));
  });

  for (final (name, bankName, accountHolder, expected) in [
    ('은행과 예금주가 없으면', null, null, '1234'),
    ('은행이 없으면', null, '홍길동', '1234 (홍길동)'),
    ('예금주가 없으면', '찬스은행', null, '찬스은행 1234'),
    ('은행과 예금주가 공백이면', ' ', ' ', '1234'),
  ]) {
    testWidgets('$name 입금 계좌에 빈 자리를 남기지 않는다', (tester) async {
      final text = await openInstruction(
        tester,
        store.copyWith(bankName: bankName, bankAccountHolder: accountHolder),
      );

      expect(text, contains('✔ 입금 계좌: $expected\n'));
    });
  }

  Future<void> pumpScreen(WidgetTester tester) => tester.pumpWidget(
    ProviderScope(
      overrides: [storeUseCaseProvider.overrideWith((ref) => mockStoreUseCase)],
      child: MaterialApp(
        home: PaymentInstructionScreen(reservation: fakeReservation),
      ),
    ),
  );

  for (final accountNumber in [null, '', ' ']) {
    testWidgets('계좌번호가 "$accountNumber"이면 안내문 대신 등록하라고 알린다', (tester) async {
      when(() => mockStoreUseCase.getStore(any())).thenAnswer(
        (_) async => right(store.copyWith(bankAccountNumber: accountNumber)),
      );
      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(find.text('입금 정보를 먼저 등록해 주세요'), findsOneWidget);
      expect(find.byType(SelectableText), findsNothing);
      expect(find.byIcon(CupertinoIcons.doc_on_doc), findsNothing);
      expect(find.byIcon(Icons.share), findsNothing);
      expect(find.text('다시 시도'), findsNothing);
    });
  }

  testWidgets('다시 읽지 못해도 이전에 읽은 점포에 계좌번호가 없으면 등록하라고 알린다', (tester) async {
    when(
      () => mockStoreUseCase.getStore(any()),
    ).thenAnswer((_) async => right(store.copyWith(bankAccountNumber: null)));
    await pumpScreen(tester);
    await tester.pumpAndSettle();
    when(() => mockStoreUseCase.getStore(any()))
        .thenAnswer((_) async => left(StoreUnknownException(message: '서버 오류')));
    ProviderScope.containerOf(
      tester.element(find.byType(PaymentInstructionScreen)),
    ).invalidate(storeDetailProvider(fakeReservation.storeSummary.id));
    await tester.pumpAndSettle();

    expect(find.text('입금 정보를 먼저 등록해 주세요'), findsOneWidget);
  });

  testWidgets('점포를 불러오지 못하면 안내문을 복사·공유할 수 없고, 다시 시도할 수 있다', (tester) async {
    when(() => mockStoreUseCase.getStore(any()))
        .thenAnswer((_) async => left(StoreUnknownException(message: '서버 오류')));
    await pumpScreen(tester);
    await tester.pumpAndSettle();
    expect(find.text('점포 정보를 불러오지 못했습니다'), findsOneWidget);
    expect(find.byType(SelectableText), findsNothing);
    expect(find.byIcon(CupertinoIcons.doc_on_doc), findsNothing);
    expect(find.byIcon(Icons.share), findsNothing);

    when(() => mockStoreUseCase.getStore(any()))
        .thenAnswer((_) async => right(store));
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();

    final text = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .data!;
    expect(text, contains(account));
    expect(find.byIcon(CupertinoIcons.doc_on_doc), findsOneWidget);
  });

  testWidgets('네트워크 오류는 자동 재시도를 기다리지 않고 알린다', (tester) async {
    when(() => mockStoreUseCase.getStore(any()))
        .thenAnswer((_) async => left(StoreNetworkException(message: '오프라인')));
    await pumpScreen(tester);
    await tester.pump(const Duration(milliseconds: 10));

    expect(find.text('점포 정보를 불러오지 못했습니다'), findsOneWidget);
  });

  testWidgets('점포가 없거나 읽을 권한이 없으면 안내문을 복사·공유할 수 없고, 다시 시도도 없다', (tester) async {
    when(() => mockStoreUseCase.getStore(any())).thenAnswer(
      (_) async => left(StorePermissionDeniedException(message: '거부')),
    );
    await pumpScreen(tester);
    await tester.pumpAndSettle();

    expect(find.text('이 점포를 볼 수 없습니다'), findsOneWidget);
    expect(find.byType(SelectableText), findsNothing);
    expect(find.byIcon(CupertinoIcons.doc_on_doc), findsNothing);
    expect(find.byIcon(Icons.share), findsNothing);
    expect(find.text('다시 시도'), findsNothing);
  });

  testWidgets('다시 읽지 못해도 이전에 읽은 점포로 안내문을 보여준다', (tester) async {
    await openInstruction(tester, store);
    when(() => mockStoreUseCase.getStore(any()))
        .thenAnswer((_) async => left(StoreNetworkException(message: '오프라인')));
    ProviderScope.containerOf(tester.element(find.byType(SelectableText)))
        .invalidate(storeDetailProvider(fakeReservation.storeSummary.id));
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 10));

    final text = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .data!;
    expect(text, contains(account));
  });
}
