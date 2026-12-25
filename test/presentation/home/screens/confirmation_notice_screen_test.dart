import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/home/screens/confirmation_notice_screen.dart';

import '../../../helpers/fake_entities.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockStoreUseCase mockStoreUseCase;

  setUp(() => mockStoreUseCase = MockStoreUseCase());

  Future<String> openNotice(WidgetTester tester, Store store) async {
    when(() => mockStoreUseCase.getStore(any()))
        .thenAnswer((_) async => right(store));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeUseCaseProvider.overrideWith((ref) => mockStoreUseCase),
        ],
        child: MaterialApp(
          home: ConfirmationNoticeScreen(reservation: fakeReservation),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return tester.widget<SelectableText>(find.byType(SelectableText)).data!;
  }

  testWidgets('이용 안내를 제목 없이 쓴 그대로 안내문에 넣는다', (tester) async {
    const notes = '[주차 안내]\n건물 뒤편에 주차해 주세요.\n\n[퇴실]\n불을 꺼 주세요.';

    final text = await openNotice(
      tester,
      fakeStore.copyWith(confirmationNotes: notes),
    );

    expect(text, contains('정문으로 오세요\n\n$notes\n\n이용해 주셔서'));
    expect(text, isNot(contains('안내사항')));
    expect(text, isNot(contains('주의사항')));
  });

  testWidgets('이용 안내가 없으면 빈 자리를 남기지 않는다', (tester) async {
    final text = await openNotice(tester, fakeStore);

    expect(text, contains('정문으로 오세요\n\n이용해 주셔서'));
  });
}
