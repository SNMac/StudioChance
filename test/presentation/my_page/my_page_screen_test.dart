import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/constants/app_constants.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/entities/store_member_info.dart';
import 'package:studio_chance/presentation/home/widgets/home_tab_bar.dart';
import 'package:studio_chance/presentation/my_page/widgets/pending_member_badge.dart';
import 'package:studio_chance/presentation/my_page/widgets/pending_member_modal.dart';
import 'package:studio_chance/presentation/providers/consent_controller.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';

import '../../helpers/fake_entities.dart';
import '../../helpers/url_launcher_stub.dart';
import 'my_page_test_harness.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(UserRole.staff);
    registerFallbackValue(ConsentType.screenshot);
  });

  testWidgets('점포 행을 탭하면 그 점포의 상세 화면을 연다', (tester) async {
    final harness = MyPageHarness(user: fakeUser);
    when(() => harness.storeUseCase.getStore(any()))
        .thenAnswer((_) async => right(fakeStore));

    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();

    await tester.tap(find.text('테스트 점포'));
    await tester.pumpAndSettle();

    expect(find.text('점포 정보 수정'), findsOneWidget);
  });

  testWidgets('삭제 예정 점포는 역할 대신 남은 기간을 표시하고, 탭하면 상세 화면을 연다', (tester) async {
    final harness = MyPageHarness(
      user: fakeUser.copyWith(
        storeInfos: [
          fakeUser.storeInfos.first.copyWith(
            deletedAt: DateTime.now().subtract(const Duration(days: 4)),
          ),
        ],
      ),
    );
    when(() => harness.storeUseCase.getStore(any()))
        .thenAnswer((_) async => right(fakeStore));

    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();

    expect(find.text('3일 후 삭제'), findsOneWidget);
    expect(find.text('관리자'), findsNothing);

    await tester.tap(find.text('테스트 점포'));
    await tester.pumpAndSettle();

    expect(find.text('점포 복구'), findsOneWidget);
  });

  testWidgets('승인 대기 중인 점포는 역할 대신 승인 대기로 표시하고, 신청을 취소할 수 있다', (tester) async {
    final applicant = fakeUser.copyWith(
      storeInfos: [
        fakeUser.storeInfos.first.copyWith(
          role: UserRole.staff,
          isPending: true,
        ),
      ],
    );
    final harness = MyPageHarness(user: applicant);
    when(() => harness.storeUseCase.cancelJoinRequest(any()))
        .thenAnswer((_) async => right(null));

    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();

    expect(find.text('승인 대기'), findsOneWidget);
    expect(find.text(UserRole.staff.displayName), findsNothing);

    await tester.tap(find.text('신청 취소'));
    await tester.pumpAndSettle();
    // 다이얼로그의 확인 버튼도 '신청 취소'다
    await tester.tap(find.text('신청 취소').last);
    await tester.pumpAndSettle();

    verify(() => harness.storeUseCase.cancelJoinRequest('store-123')).called(1);
  });

  testWidgets('신청을 취소하는 동안 로딩을 보여주고 다시 취소할 수 없다', (tester) async {
    final harness = MyPageHarness(
      user: fakeUser.copyWith(
        storeInfos: [fakeUser.storeInfos.first.copyWith(isPending: true)],
      ),
    );
    final canceling = Completer<Either<Exception, void>>();
    when(() => harness.storeUseCase.cancelJoinRequest(any()))
        .thenAnswer((_) => canceling.future);
    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    await tester.tap(find.text('신청 취소'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('신청 취소').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('신청 취소'), warnIfMissed: false);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('닫기'), findsNothing);
    canceling.complete(right(null));
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    verify(() => harness.storeUseCase.cancelJoinRequest('store-123')).called(1);
  });

  group('닉네임 저장 실패', () {
    late Completer<Either<Exception, void>> saving;

    Future<void> openAndSave(WidgetTester tester) async {
      saving = Completer();
      final harness = MyPageHarness(
        user: fakeUser,
        initialLocation: '/my-page/account/nickname',
      );
      when(() => harness.userUseCase.getCurrentUser())
          .thenAnswer((_) async => right(fakeUser));
      when(
        () => harness.userUseCase.updateUser(
          uid: any(named: 'uid'),
          nickname: any(named: 'nickname'),
        ),
      ).thenAnswer((_) => saving.future);
      await tester.pumpWidget(harness.build());
      await tester.pumpAndSettle();
      await tester.tap(find.text('완료'));
      await tester.pump();
    }

    // 본문은 showCustomAlertDialog가 글자 사이에 ZWJ를 넣어 정확히 매칭되지 않으므로
    // title만 검증한다.
    testWidgets('화면에 남아 있으면 한 번만 알리고 닫지 않는다', (tester) async {
      await openAndSave(tester);
      saving.complete(left(Exception('네트워크 오류')));
      await tester.pumpAndSettle();

      expect(find.text('오류'), findsOneWidget);
      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();
      expect(find.text('오류'), findsNothing);
      expect(find.text('닉네임 변경'), findsOneWidget);
    });

    testWidgets('저장하는 동안 화면을 떠났어도 알린다', (tester) async {
      await openAndSave(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('닉네임 변경'), findsNothing);

      saving.complete(left(Exception('네트워크 오류')));
      await tester.pumpAndSettle();

      expect(find.text('오류'), findsOneWidget);
    });
  });

  testWidgets('승인 대기 점포 행은 탭해도 상세 화면을 열지 않는다', (tester) async {
    final applicant = fakeUser.copyWith(
      storeInfos: [fakeUser.storeInfos.first.copyWith(isPending: true)],
    );
    final harness = MyPageHarness(user: applicant);

    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();

    await tester.tap(find.text('테스트 점포'));
    await tester.pumpAndSettle();

    expect(find.text('점포 정보 수정'), findsNothing);
    verifyNever(() => harness.storeUseCase.getStore(any()));
  });

  testWidgets('점포 상세에서 연 승인 대기 모달의 승인이 실패하면 오류 다이얼로그로 알린다', (tester) async {
    final harness = MyPageHarness(user: fakeUser);
    final store = fakeStore.copyWith(
      waitingMemberInfos: [
        StoreMemberInfo(
          user: fakeUser.copyWith(id: 'applicant-1', nickname: '홍길동'),
          role: UserRole.staff,
        ),
      ],
    );
    when(() => harness.storeUseCase.getStore(any()))
        .thenAnswer((_) async => right(store));
    when(
      () => harness.storeUseCase.approveMember(
        storeId: any(named: 'storeId'),
        targetUid: any(named: 'targetUid'),
        role: any(named: 'role'),
      ),
    ).thenAnswer((_) async => left(Exception('네트워크 오류')));

    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();

    await tester.tap(find.text('테스트 점포'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('승인 대기'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('승인'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();

    // 실패는 뒤에 깔린 마이페이지가 한 번만 알린다
    expect(find.text('오류'), findsOneWidget);
    expect(find.text('잠시 후 다시 시도해 주세요.'), findsOneWidget);
  });

  testWidgets('승인이 끝나기 전에 모달을 닫아도 실패를 알린다', (tester) async {
    final harness = MyPageHarness(user: fakeUser);
    final store = fakeStore.copyWith(
      waitingMemberInfos: [
        StoreMemberInfo(
          user: fakeUser.copyWith(id: 'applicant-1', nickname: '홍길동'),
          role: UserRole.staff,
        ),
      ],
    );
    final result = Completer<Either<Exception, void>>();
    when(() => harness.storeUseCase.getStore(any()))
        .thenAnswer((_) async => right(store));
    when(
      () => harness.storeUseCase.approveMember(
        storeId: any(named: 'storeId'),
        targetUid: any(named: 'targetUid'),
        role: any(named: 'role'),
      ),
    ).thenAnswer((_) => result.future);

    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    await tester.tap(find.text('테스트 점포'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('승인 대기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('승인'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('확인'));
    // 로딩 인디케이터가 도는 동안은 pumpAndSettle이 끝나지 않는다
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    Navigator.of(tester.element(find.byType(PendingMemberModal))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(PendingMemberModal), findsNothing);

    result.complete(left(Exception('네트워크 오류')));
    await tester.pumpAndSettle();

    expect(find.text('오류'), findsOneWidget);
  });

  testWidgets('승인이 끝나기 전에 다른 탭으로 옮겨도 그 탭 위에 실패를 한 번 알린다', (tester) async {
    final harness = MyPageHarness(user: fakeUser);
    final store = fakeStore.copyWith(
      waitingMemberInfos: [
        StoreMemberInfo(
          user: fakeUser.copyWith(id: 'applicant-1', nickname: '홍길동'),
          role: UserRole.staff,
        ),
      ],
    );
    final result = Completer<Either<Exception, void>>();
    when(() => harness.storeUseCase.getStore(any()))
        .thenAnswer((_) async => right(store));
    when(
      () => harness.storeUseCase.approveMember(
        storeId: any(named: 'storeId'),
        targetUid: any(named: 'targetUid'),
        role: any(named: 'role'),
      ),
    ).thenAnswer((_) => result.future);

    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    await tester.tap(find.text('테스트 점포'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('승인 대기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('승인'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('확인'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // 모달을 닫고 점포 상세에서 뒤로 간 다음 홈 탭으로 옮긴다
    Navigator.of(tester.element(find.byType(PendingMemberModal))).pop();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('홈'));
    await tester.pumpAndSettle();
    expect(find.text('홈 화면'), findsOneWidget);

    result.complete(left(Exception('네트워크 오류')));
    await tester.pumpAndSettle();

    expect(find.text('홈 화면'), findsOneWidget);
    expect(find.text('오류'), findsOneWidget);
  });

  group('다른 탭에 다녀오면', () {
    late MyPageHarness harness;
    late Store store;

    Store storeWith({int waiting = 0, String address = '주소'}) =>
        fakeStore.copyWith(
          address: address,
          waitingMemberInfos: [
            for (var i = 0; i < waiting; i++)
              StoreMemberInfo(
                user: fakeUser.copyWith(id: 'applicant-$i'),
                role: UserRole.staff,
              ),
          ],
        );

    Future<ProviderContainer> pumpMyPage(WidgetTester tester) async {
      harness = MyPageHarness(user: fakeUser);
      when(() => harness.storeUseCase.getStore(any()))
          .thenAnswer((_) async => right(store));
      await tester.pumpWidget(harness.build());
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(tester.element(find.byType(HomeTabBar)));
    }

    /// 홈에서 안내문을 열었다 닫는 것처럼 점포를 조회하고 놓는다
    Future<Store?> openNotice(
      WidgetTester tester,
      ProviderContainer container,
    ) async {
      final provider = storeDetailProvider(fakeStore.id);
      final subscription = container.listen(provider, (_, _) {});
      await tester.pumpAndSettle();
      final store = subscription.read().value;
      subscription.close();
      await tester.pumpAndSettle();
      return store;
    }

    testWidgets('그사이 들어온 가입 신청이 배지에 보인다', (tester) async {
      store = storeWith();
      final container = await pumpMyPage(tester);
      expect(find.byType(PendingMemberBadge), findsNothing);

      await tester.tap(find.text('홈'));
      await tester.pumpAndSettle();
      await openNotice(tester, container);
      store = storeWith(waiting: 1);
      await tester.tap(find.text('마이페이지'));
      await tester.pumpAndSettle();

      expect(find.byType(PendingMemberBadge), findsOneWidget);
    });

    testWidgets('새로 조회하는 동안 배지는 이전 인원을 보여준다', (tester) async {
      store = storeWith(waiting: 1);
      await pumpMyPage(tester);
      await tester.tap(find.text('홈'));
      await tester.pumpAndSettle();

      final reload = Completer<Either<Exception, Store>>();
      when(() => harness.storeUseCase.getStore(any()))
          .thenAnswer((_) => reload.future);
      await tester.tap(find.text('마이페이지'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('승인 대기 1명')), findsOneWidget);

      reload.complete(right(storeWith(waiting: 2)));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('승인 대기 2명')), findsOneWidget);
    });

    testWidgets('숨은 마이페이지가 홈의 안내문에 예전 점포 정보를 남기지 않는다', (tester) async {
      store = storeWith(address: '예전 주소');
      final container = await pumpMyPage(tester);
      await tester.tap(find.text('홈'));
      await tester.pumpAndSettle();
      expect((await openNotice(tester, container))?.address, '예전 주소');

      store = storeWith(address: '새 주소');

      expect((await openNotice(tester, container))?.address, '새 주소');
    });

    testWidgets('홈에서 동의를 저장하지 못해도 숨은 마이페이지는 알리지 않는다', (tester) async {
      store = storeWith();
      final container = await pumpMyPage(tester);
      await tester.tap(find.text('홈'));
      await tester.pumpAndSettle();
      when(
        () => harness.consentUseCase.saveConsent(
          uid: any(named: 'uid'),
          type: any(named: 'type'),
          isAgreed: any(named: 'isAgreed'),
        ),
      ).thenAnswer((_) async => left(Exception('네트워크 오류')));

      // 예약 모달이 저장하고 실패도 스스로 알린다
      final isSaved = await container
          .read(consentControllerProvider.notifier)
          .save(ConsentType.screenshot, isAgreed: true);
      await tester.pumpAndSettle();

      expect(isSaved, isFalse);
      expect(find.text('오류'), findsNothing);
    });
  });

  testWidgets('프로필을 탭하면 계정 화면을 연다', (tester) async {
    await tester.pumpWidget(MyPageHarness(user: fakeUser).build());
    await tester.pumpAndSettle();

    await tester.tap(find.text(fakeUser.nickname!));
    await tester.pumpAndSettle();

    expect(find.text('소셜 로그인 연동'), findsOneWidget);
  });

  group('하단 메뉴', () {
    Future<void> tapRow(WidgetTester tester, String title) async {
      await tester.pumpWidget(MyPageHarness(user: fakeUser).build());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(title));
      await tester.tap(find.text(title));
    }

    testWidgets('문의하기는 지원 주소로 메일 앱을 연다', (tester) async {
      final launched = stubUrlLauncher(tester);

      await tapRow(tester, '문의하기');
      await tester.pumpAndSettle();

      expect(launched.single, startsWith('mailto:$supportEmail?'));
      expect(find.text('메일 앱을 열 수 없습니다'), findsNothing);
    });

    testWidgets('메일 앱을 열 수 없으면 알리고 주소를 복사할 수 있다', (tester) async {
      stubUrlLauncher(tester, opens: false);
      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await tapRow(tester, '문의하기');
      await tester.pumpAndSettle();
      expect(find.text('메일 앱을 열 수 없습니다'), findsOneWidget);
      await tester.tap(find.text('주소 복사'));
      await tester.pumpAndSettle();

      expect(copied, supportEmail);
    });

    for (final (title, url) in [
      ('개인정보 처리방침', privacyPolicyUrl),
      ('이용약관', termsUrl),
    ]) {
      testWidgets('$title을 앱 안에서 연다', (tester) async {
        final launched = stubUrlLauncher(tester);

        await tapRow(tester, title);
        await tester.pumpAndSettle();

        expect(launched, [url]);
      });
    }

    testWidgets('문서를 열 수 없으면 알리고 주소를 보여준다', (tester) async {
      stubUrlLauncher(tester, opens: false);

      await tapRow(tester, '이용약관');
      await tester.pumpAndSettle();

      expect(find.text('페이지를 열 수 없습니다'), findsOneWidget);
      expect(find.textContaining(termsUrl), findsOneWidget);
    });

    testWidgets('리뷰 및 별점 주기는 출시 전이라 준비 중이라고 알린다', (tester) async {
      await tapRow(tester, '리뷰 및 별점 주기');
      // pumpAndSettle은 토스트가 사라질 때까지 기다린다
      await tester.pump();

      expect(find.text('준비 중입니다'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('앱 버전을 보여주고, 오픈소스 라이선스를 탭하면 라이선스 화면을 연다', (tester) async {
      await tapRow(tester, '오픈소스 라이선스');
      expect(find.text('1.2.3'), findsOneWidget);
      await tester.pumpAndSettle();

      expect(find.text('테스트 앱'), findsOneWidget);
    });
  });
}
