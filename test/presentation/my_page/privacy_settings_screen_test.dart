import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_switch_button.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

import '../../helpers/fake_entities.dart';
import 'my_page_test_harness.dart';

void main() {
  const titles = {
    ConsentType.screenshot: 'AI 스크린샷 자동 입력',
    ConsentType.usageData: '사용 데이터 수집',
  };

  setUpAll(() => registerFallbackValue(<ConsentType, bool>{}));

  User userAgreedTo(Set<ConsentType> types) => fakeUser.copyWith(
    agreedNoticeVersions: {for (final type in types) type: type.noticeVersion},
  );

  /// 마이페이지에서 '개인정보 설정'을 눌러 연다
  Future<MyPageHarness> openSettings(WidgetTester tester, User user) async {
    final harness = MyPageHarness(user: user);
    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('개인정보 설정'), 100);
    await tester.tap(find.text('개인정보 설정'));
    await tester.pumpAndSettle();
    return harness;
  }

  Finder switchOf(ConsentType type) => find.descendant(
    of: find.widgetWithText(TitleSwitchButton, titles[type]!),
    matching: find.byType(Switch),
  );

  bool isOn(WidgetTester tester, ConsentType type) =>
      tester.widget<Switch>(switchOf(type)).value;

  testWidgets('계정에 저장된 동의를 보여준다', (tester) async {
    await openSettings(tester, userAgreedTo({ConsentType.screenshot}));

    expect(isOn(tester, ConsentType.screenshot), isTrue);
    expect(isOn(tester, ConsentType.usageData), isFalse);
  });

  for (final type in titles.keys) {
    for (final isAgreed in [true, false]) {
      testWidgets('${titles[type]}: ${isAgreed ? '켜면 동의' : '끄면 철회'}를 저장한다', (
        tester,
      ) async {
        final harness = await openSettings(
          tester,
          userAgreedTo(isAgreed ? {} : {type}),
        );
        when(
          () => harness.consentUseCase.saveConsents(
            uid: fakeUser.id,
            agreements: {type: isAgreed},
          ),
        ).thenAnswer((_) async {
          harness.user = userAgreedTo(isAgreed ? {type} : {});
          return right(null);
        });

        await tester.tap(switchOf(type));
        await tester.pumpAndSettle();

        expect(isOn(tester, type), isAgreed);
        verify(
          () => harness.consentUseCase.saveConsents(
            uid: fakeUser.id,
            agreements: {type: isAgreed},
          ),
        ).called(1);
      });
    }
  }

  testWidgets('동의마다 자세한 안내를 연다', (tester) async {
    await openSettings(tester, userAgreedTo({}));

    for (final (index, title) in ['보내는 항목', '수집하는 항목'].indexed) {
      await tester.tap(find.text('자세히 보기').at(index));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }

    expect(isOn(tester, ConsentType.screenshot), isFalse);
    expect(isOn(tester, ConsentType.usageData), isFalse);
  });

  testWidgets('이 화면에서 바꾼 뒤에도 다른 기기에서 바꾼 동의를 보여준다', (tester) async {
    const type = ConsentType.usageData;
    final harness = await openSettings(tester, userAgreedTo({}));
    when(
      () => harness.consentUseCase.saveConsents(
        uid: any(named: 'uid'),
        agreements: any(named: 'agreements'),
      ),
    ).thenAnswer((_) async {
      harness.user = userAgreedTo({type});
      return right(null);
    });
    await tester.tap(switchOf(type));
    await tester.pumpAndSettle();
    expect(isOn(tester, type), isTrue);

    // 다른 기기에서 철회하면 ConsentSyncController가 사용자 정보를 다시 읽는다
    harness.user = userAgreedTo({});
    ProviderScope.containerOf(tester.element(switchOf(type)))
        .invalidate(currentUserProvider);
    await tester.pumpAndSettle();

    expect(isOn(tester, type), isFalse);
  });

  testWidgets('저장한 뒤 사용자 정보를 다시 읽지 못해도 바꾼 값을 보여준다', (tester) async {
    const type = ConsentType.usageData;
    final harness = await openSettings(tester, userAgreedTo({}));
    when(
      () => harness.consentUseCase.saveConsents(
        uid: any(named: 'uid'),
        agreements: any(named: 'agreements'),
      ),
    ).thenAnswer((_) async {
      harness.userError = UserNetworkException(message: '오프라인');
      return right(null);
    });

    await tester.tap(switchOf(type));
    await tester.pumpAndSettle();
    // Riverpod의 자동 재시도가 모두 끝날 때까지 기다린다
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(seconds: 10));
    }

    final user = ProviderScope.containerOf(tester.element(switchOf(type)))
        .read(currentUserProvider);
    expect(user.isLoading, isFalse);
    expect(user.hasError, isTrue);
    expect(isOn(tester, type), isTrue);
  });

  testWidgets('저장하지 못하면 한 번 알리고 토글을 되돌린다', (tester) async {
    final harness = await openSettings(
      tester,
      userAgreedTo({ConsentType.usageData}),
    );
    final error = UserNetworkException(message: '오프라인');
    when(
      () => harness.consentUseCase.saveConsents(
        uid: any(named: 'uid'),
        agreements: any(named: 'agreements'),
      ),
    ).thenAnswer((_) async => left(error));

    await tester.tap(switchOf(ConsentType.usageData));
    await tester.pumpAndSettle();

    expect(find.text(error.title), findsOneWidget);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(isOn(tester, ConsentType.usageData), isTrue);
  });
}
