import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/home/screens/payment_instruction_screen.dart';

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
}
