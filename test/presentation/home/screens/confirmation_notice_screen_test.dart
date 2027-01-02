import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/home/screens/confirmation_notice_screen.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';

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

  Future<void> pumpScreen(WidgetTester tester) => tester.pumpWidget(
    ProviderScope(
      overrides: [storeUseCaseProvider.overrideWith((ref) => mockStoreUseCase)],
      child: MaterialApp(
        home: ConfirmationNoticeScreen(reservation: fakeReservation),
      ),
    ),
  );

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
        .thenAnswer((_) async => right(fakeStore));
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();

    final text = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .data!;
    expect(text, contains('정문으로 오세요'));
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
    await openNotice(tester, fakeStore);
    when(() => mockStoreUseCase.getStore(any()))
        .thenAnswer((_) async => left(StoreNetworkException(message: '오프라인')));
    ProviderScope.containerOf(tester.element(find.byType(SelectableText)))
        .invalidate(storeDetailProvider(fakeReservation.storeSummary.id));
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 10));

    final text = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .data!;
    expect(text, contains('정문으로 오세요'));
  });
}
