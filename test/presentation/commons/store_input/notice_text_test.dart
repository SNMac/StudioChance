import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/home/screens/confirmation_notice_screen.dart';
import 'package:studio_chance/presentation/home/screens/payment_instruction_screen.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

import '../../../helpers/fake_entities.dart';
import '../../../helpers/mocks.dart';

/// 고객에게 복사해 보내는 글이라 미리보기와 실제 안내문의 전체 문안을 고정한다
void main() {
  final store = fakeStore.copyWith(
    bankName: '찬스은행',
    bankAccountNumber: '1234',
    bankAccountHolder: '홍길동',
    paymentNotes: '3시간 안에 입금해 주세요.\n환불은 3일 전까지 가능합니다.',
    confirmationNotes: '[퇴실]\n불을 꺼 주세요.',
  );

  Future<String> textOf(WidgetTester tester, Widget screen) async {
    final storeUseCase = MockStoreUseCase();
    when(() => storeUseCase.getStore(any()))
        .thenAnswer((_) async => right(store));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeUseCaseProvider.overrideWith((ref) => storeUseCase),
          currentUserProvider.overrideWith((ref) async => fakeUser),
        ],
        child: MaterialApp(home: screen),
      ),
    );
    await tester.pumpAndSettle();
    return tester.widget<SelectableText>(find.byType(SelectableText)).data!;
  }

  group('입금 안내문', () {
    testWidgets('실제 안내문', (tester) async {
      final text = await textOf(
        tester,
        PaymentInstructionScreen(reservation: fakeReservation),
      );

      expect(
        text,
        '[테스트 점포 예약 입금 안내]\n'
        '안녕하세요, 테스트 점포입니다.\n'
        '\n'
        '아래 내용으로 예약이 진행되었으며, 입금을 완료해 주시면 예약이 확정됩니다.\n'
        '\n'
        '• 예약자명: 홍길동\n'
        '• 예약자 전화번호: 010-1234-5678\n'
        '• 예약 시간: 2026년 05월 01일 (금) 10시 ~ 12시 (2시간)\n'
        '• 예약 인원: 4인\n'
        '• 요금 안내: 45,000원\n'
        '\n'
        '✔ 입금 계좌: 찬스은행 1234 (홍길동)\n'
        '\n'
        '3시간 안에 입금해 주세요.\n'
        '환불은 3일 전까지 가능합니다.\n'
        '\n'
        '예약자와 실제 이용자의 이름 및 전화번호가 다를 경우 미리 알려 주세요.\n'
        '입금 확인 후 예약 확정 안내를 드리겠습니다.\n'
        '\n'
        '감사합니다.',
      );
    });

    testWidgets('입력한 것이 없는 미리보기는 모두 자리표시로 채운다', (tester) async {
      final text = await textOf(tester, const PaymentInstructionScreen());

      expect(
        text,
        '[{점포명} 예약 입금 안내]\n'
        '안녕하세요, {점포명}입니다.\n'
        '\n'
        '아래 내용으로 예약이 진행되었으며, 입금을 완료해 주시면 예약이 확정됩니다.\n'
        '\n'
        '• 예약자명: {예약자명}\n'
        '• 예약자 전화번호: {예약자 전화번호}\n'
        '• 예약 시간: {yyyy}년 {mm}월 {dd}일 ({요일}) {hh}시 ~ {hh}시 ({n}시간)\n'
        '• 예약 인원: {예약 인원}인\n'
        '• 요금 안내: {요금}원\n'
        '\n'
        '✔ 입금 계좌: {은행} {계좌번호} ({예금주})\n'
        '\n'
        '예약자와 실제 이용자의 이름 및 전화번호가 다를 경우 미리 알려 주세요.\n'
        '입금 확인 후 예약 확정 안내를 드리겠습니다.\n'
        '\n'
        '감사합니다.',
      );
    });

    testWidgets('미리보기에 입력한 계좌와 안내를 넣는다', (tester) async {
      final text = await textOf(
        tester,
        PaymentInstructionScreen(previewStoreToEdit: store),
      );

      expect(
        text,
        contains(
          '• 요금 안내: {요금}원\n'
          '\n'
          '✔ 입금 계좌: 찬스은행 1234 (홍길동)\n'
          '\n'
          '3시간 안에 입금해 주세요.\n'
          '환불은 3일 전까지 가능합니다.\n'
          '\n'
          '예약자와',
        ),
      );
    });
  });

  group('확정 안내문', () {
    testWidgets('실제 안내문', (tester) async {
      final text = await textOf(
        tester,
        ConfirmationNoticeScreen(reservation: fakeReservation),
      );

      expect(
        text,
        '[테스트 점포 예약 확정 안내]\n'
        '안녕하세요, 테스트 점포입니다.\n'
        '\n'
        '입금 확인이 완료되어 예약이 확정되었습니다. 예약 정보를 아래에 다시 한 번 안내드립니다.\n'
        '\n'
        '• 예약자명: 홍길동\n'
        '• 예약자 전화번호: 010-1234-5678\n'
        '• 예약 시간: 2026년 05월 01일 (금) 10시 ~ 12시 (2시간)\n'
        '• 예약 인원: 4인\n'
        '• 이용 장소: 서울시 강남구 테헤란로 1 101호 정문으로 오세요\n'
        '\n'
        '[퇴실]\n'
        '불을 꺼 주세요.\n'
        '\n'
        '이용해 주셔서 감사합니다! 좋은 시간 보내세요. 🙇‍♂️',
      );
    });

    testWidgets('입력한 것이 없는 미리보기는 모두 자리표시로 채운다', (tester) async {
      final text = await textOf(tester, const ConfirmationNoticeScreen());

      expect(
        text,
        '[{점포명} 예약 확정 안내]\n'
        '안녕하세요, {점포명}입니다.\n'
        '\n'
        '입금 확인이 완료되어 예약이 확정되었습니다. 예약 정보를 아래에 다시 한 번 안내드립니다.\n'
        '\n'
        '• 예약자명: {예약자명}\n'
        '• 예약자 전화번호: {예약자 전화번호}\n'
        '• 예약 시간: {yyyy}년 {mm}월 {dd}일 ({요일}) {hh}시 ~ {hh}시 ({n}시간)\n'
        '• 예약 인원: {예약 인원}인\n'
        '• 이용 장소: {이용 장소}\n'
        '\n'
        '이용해 주셔서 감사합니다! 좋은 시간 보내세요. 🙇‍♂️',
      );
    });

    testWidgets('미리보기에 입력한 이용 장소와 안내를 넣는다', (tester) async {
      final text = await textOf(
        tester,
        ConfirmationNoticeScreen(previewStoreToEdit: store),
      );

      expect(
        text,
        contains(
          '• 이용 장소: 서울시 강남구 테헤란로 1 101호 정문으로 오세요\n'
          '\n'
          '[퇴실]\n'
          '불을 꺼 주세요.\n'
          '\n'
          '이용해',
        ),
      );
    });
  });
}
