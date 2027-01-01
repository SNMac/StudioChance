import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/common/exceptions/auth_exceptions.dart';
import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/text_action_button.dart';
import 'package:studio_chance/router/router_path.dart';

import '../../helpers/fake_entities.dart';
import 'my_page_test_harness.dart';

void main() {
  setUpAll(() => registerFallbackValue(SocialProvider.google));

  Future<MyPageHarness> pumpAccountScreen(
    WidgetTester tester, {
    required List<SocialProvider> linked,
    SocialProvider? signUpProvider,
  }) async {
    final harness = MyPageHarness(
      user: fakeUser.copyWith(signUpProvider: signUpProvider),
      initialLocation: SCRoute.account.fullPath,
    )..linkedProviders = linked;
    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    return harness;
  }

  testWidgets('닉네임을 탭하면 닉네임 변경 화면을 연다', (tester) async {
    await pumpAccountScreen(tester, linked: [SocialProvider.google]);

    // 행 제목과 가짜 사용자의 닉네임이 모두 '닉네임'이다
    await tester.tap(find.text('닉네임').first);
    await tester.pumpAndSettle();

    expect(find.text('닉네임 변경'), findsOneWidget);
  });

  testWidgets('로그아웃은 확인을 받은 뒤에 한다', (tester) async {
    final harness = await pumpAccountScreen(
      tester,
      linked: [SocialProvider.google],
    );
    when(() => harness.authUseCase.signOut()).thenAnswer((_) async {});

    await tester.tap(find.text('로그아웃'));
    await tester.pumpAndSettle();
    verifyNever(() => harness.authUseCase.signOut());
    await tester.tap(find.text('로그아웃').last);
    await tester.pumpAndSettle();

    verify(() => harness.authUseCase.signOut()).called(1);
  });

  testWidgets('로그아웃하는 동안 로딩을 보여주고 다른 버튼을 막는다', (tester) async {
    final harness = await pumpAccountScreen(
      tester,
      linked: [SocialProvider.google],
    );
    final signOut = Completer<void>();
    when(() => harness.authUseCase.signOut()).thenAnswer((_) => signOut.future);

    await tester.tap(find.text('로그아웃'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('로그아웃').last);
    // 로딩 표시는 계속 움직여 pumpAndSettle이 끝나지 않는다
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('로그아웃'), warnIfMissed: false);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('로그아웃할까요?'), findsNothing);

    signOut.complete();
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    verify(() => harness.authUseCase.signOut()).called(1);
  });

  testWidgets('로그아웃에 실패하면 오류를 알리고 다시 로그아웃할 수 있다', (tester) async {
    final harness = await pumpAccountScreen(
      tester,
      linked: [SocialProvider.google],
    );
    when(() => harness.authUseCase.signOut())
        .thenAnswer((_) async => throw Exception('네트워크 오류'));

    await tester.tap(find.text('로그아웃'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('로그아웃').last);
    await tester.pumpAndSettle();

    expect(find.text('오류'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('로그아웃'));
    await tester.pumpAndSettle();
    expect(find.text('로그아웃할까요?'), findsOneWidget);
  });

  group('소셜 로그인 연동', () {
    testWidgets('연결하지 않은 소셜 계정은 확인을 받고 연결하며, 끝나면 해제할 수 있다', (tester) async {
      final harness = await pumpAccountScreen(
        tester,
        linked: [SocialProvider.google],
      );
      when(() => harness.authUseCase.linkProvider(any())).thenAnswer((_) async {
        harness.linkedProviders = SocialProvider.values;
        return right(null);
      });

      await tester.tap(find.text('연결하기'));
      await tester.pumpAndSettle();
      verifyNever(() => harness.authUseCase.linkProvider(any()));
      await tester.tap(find.text('연결'));
      await tester.pumpAndSettle();

      verify(() => harness.authUseCase.linkProvider(SocialProvider.apple))
          .called(1);
      expect(find.text('연결하기'), findsNothing);
      expect(find.text('해제'), findsNWidgets(2));
    });

    testWidgets('하나만 연결되어 있으면 해제를 눌러도 아무 일도 하지 않는다', (tester) async {
      final harness = await pumpAccountScreen(
        tester,
        linked: [SocialProvider.google],
      );

      await tester.tap(find.text('해제'));
      await tester.pumpAndSettle();

      expect(find.text('Google 연결을 해제할까요?'), findsNothing);
      verifyNever(() => harness.authUseCase.unlinkProvider(any()));
    });

    testWidgets('둘 다 연결되어 있으면 확인을 받고 해제하며, 끝나면 다시 연결할 수 있다', (tester) async {
      final harness = await pumpAccountScreen(
        tester,
        linked: SocialProvider.values,
      );
      when(() => harness.authUseCase.unlinkProvider(any()))
          .thenAnswer((_) async {
            harness.linkedProviders = [SocialProvider.apple];
            return right(null);
          });

      // Google, Apple 순서로 나온다
      await tester.tap(find.text('해제').first);
      await tester.pumpAndSettle();
      verifyNever(() => harness.authUseCase.unlinkProvider(any()));
      await tester.tap(find.text('해제').last);
      await tester.pumpAndSettle();

      verify(() => harness.authUseCase.unlinkProvider(SocialProvider.google))
          .called(1);
      expect(find.text('연결하기'), findsOneWidget);
    });

    testWidgets('가입할 때 쓴 계정은 해제 버튼 없이 표시하고, 나중에 연동한 계정만 해제할 수 있다', (
      tester,
    ) async {
      await pumpAccountScreen(
        tester,
        linked: SocialProvider.values,
        signUpProvider: SocialProvider.google,
      );

      expect(find.text('가입한 계정'), findsOneWidget);
      await tester.tap(find.text('해제'));
      await tester.pumpAndSettle();

      expect(find.text('Apple 연결을 해제할까요?'), findsOneWidget);
    });

    // Firebase가 가입할 때 쓴 계정의 연동을 같은 이메일의 다른 소셜 계정으로 바꾼 경우
    testWidgets('가입할 때 쓴 계정이 연동되어 있지 않으면 다시 연결할 수 있다', (tester) async {
      await pumpAccountScreen(
        tester,
        linked: [SocialProvider.apple],
        signUpProvider: SocialProvider.google,
      );

      expect(find.text('가입한 계정'), findsNothing);
      await tester.tap(find.text('연결하기'));
      await tester.pumpAndSettle();

      expect(find.text('Google 계정을 연결할까요?'), findsOneWidget);
    });

    testWidgets('연결에 실패하면 오류를 한 번만 알리고 상태를 그대로 둔다', (tester) async {
      final harness = await pumpAccountScreen(
        tester,
        linked: [SocialProvider.google],
      );
      final error = AuthCredentialAlreadyInUseException(message: '이미 사용 중');
      when(() => harness.authUseCase.linkProvider(any()))
          .thenAnswer((_) async => left(error));

      await tester.tap(find.text('연결하기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('연결'));
      await tester.pumpAndSettle();

      expect(find.text(error.title), findsOneWidget);
      expect(find.text('연결하기'), findsOneWidget);
    });

    testWidgets('인증 창을 닫으면 오류를 알리지 않는다', (tester) async {
      final harness = await pumpAccountScreen(
        tester,
        linked: [SocialProvider.google],
      );
      final error = AuthCancelledException();
      when(() => harness.authUseCase.linkProvider(any()))
          .thenAnswer((_) async => left(error));

      await tester.tap(find.text('연결하기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('연결'));
      await tester.pumpAndSettle();

      expect(find.text(error.title), findsNothing);
      expect(find.text('확인'), findsNothing);
    });
  });

  const blockingStores = [(id: 'store-123', name: '테스트 점포')];
  final accountDeletionButton = find.widgetWithText(TextActionButton, '계정 삭제');

  testWidgets('계정 삭제는 막는 점포가 없으면 확인 화면을 열고, 그 화면에서 눌러야 삭제한다', (tester) async {
    final harness = MyPageHarness(
      user: fakeUser,
      initialLocation: SCRoute.account.fullPath,
    );
    when(() => harness.authUseCase.findStoresBlockingDeletion())
        .thenAnswer((_) async => right([]));
    when(() => harness.authUseCase.delete())
        .thenAnswer((_) async => right(null));

    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();

    await tester.tap(accountDeletionButton);
    await tester.pumpAndSettle();
    verifyNever(() => harness.authUseCase.delete());
    expect(find.text('계정을 삭제할까요?'), findsOneWidget);

    await tester.tap(accountDeletionButton);
    await tester.pumpAndSettle();

    verify(() => harness.authUseCase.delete()).called(1);
    expect(find.text('오류'), findsNothing);
  });

  testWidgets('계정 삭제를 확인하는 동안 뒤로 가면 계정 삭제 화면을 열지 않는다', (tester) async {
    final harness = MyPageHarness(
      user: fakeUser,
      initialLocation: SCRoute.account.fullPath,
    );
    final checking = Completer<Either<Exception, List<StoreRef>>>();
    when(() => harness.authUseCase.findStoresBlockingDeletion())
        .thenAnswer((_) => checking.future);
    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    await tester.tap(accountDeletionButton);
    await tester.pump();

    // 닫히는 애니메이션이 끝나기 전에 확인이 끝난다
    harness.router.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    checking.complete(right([]));
    await tester.pumpAndSettle();

    expect(find.text('계정을 삭제할까요?'), findsNothing);
    expect(harness.router.state.uri.path, SCRoute.myPage.fullPath);
  });

  testWidgets('계정 삭제가 막히면 막힌 점포를 보여주고, 행을 탭하면 그 점포 상세로 간다', (tester) async {
    final harness = MyPageHarness(
      user: fakeUser,
      initialLocation: SCRoute.account.fullPath,
    );
    when(() => harness.storeUseCase.getStore(any()))
        .thenAnswer((_) async => right(fakeStore));
    when(() => harness.authUseCase.findStoresBlockingDeletion())
        .thenAnswer((_) async => right(blockingStores));

    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();

    await tester.tap(accountDeletionButton);
    await tester.pumpAndSettle();

    expect(find.text('계정을 삭제하기 전에'), findsOneWidget);
    expect(accountDeletionButton, findsNothing);

    await tester.tap(find.text('테스트 점포'));
    await tester.pumpAndSettle();

    expect(find.text('점포 정보 수정'), findsOneWidget);
    verifyNever(() => harness.authUseCase.delete());
  });

  testWidgets('계정 삭제 안내에서 연 점포를 삭제하고 돌아오면 계정 삭제 확인이 된다', (tester) async {
    final harness = MyPageHarness(
      user: fakeUser,
      initialLocation: SCRoute.account.fullPath,
    );
    when(() => harness.storeUseCase.getStore(any()))
        .thenAnswer((_) async => right(fakeStore));
    when(() => harness.storeUseCase.softDeleteStore(any()))
        .thenAnswer((_) async => right(null));
    when(() => harness.authUseCase.findStoresBlockingDeletion())
        .thenAnswer((_) async => right(blockingStores));

    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    await tester.tap(accountDeletionButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('테스트 점포'));
    await tester.pumpAndSettle();

    // 삭제하면 사용자 정보를 다시 읽고, 그 점포는 삭제 예정 점포가 되어 계정 삭제를 막지 않는다
    harness.user = fakeUser.copyWith(
      storeInfos: [
        fakeUser.storeInfos.first.copyWith(deletedAt: DateTime.now()),
      ],
    );
    await tester.tap(find.text('점포 삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();

    expect(find.text('계정을 삭제할까요?'), findsOneWidget);
    expect(accountDeletionButton, findsOneWidget);
  });

  testWidgets('계정 삭제 안내에서 연 점포의 멤버를 모두 내보내고 돌아오면 다시 확인해 계정 삭제 확인이 된다', (
    tester,
  ) async {
    final harness = MyPageHarness(
      user: fakeUser,
      initialLocation: SCRoute.account.fullPath,
    );
    when(() => harness.storeUseCase.getStore(any()))
        .thenAnswer((_) async => right(fakeStore));
    var checks = 0;
    // 처음엔 막히고, 점포 상세에서 돌아온 뒤에는 막지 않는다 (멤버를 모두 내보냄)
    when(() => harness.authUseCase.findStoresBlockingDeletion())
        .thenAnswer((_) async => right(checks++ == 0 ? blockingStores : []));

    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    await tester.tap(accountDeletionButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('테스트 점포'));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.text('점포 정보 수정'))).pop();
    await tester.pumpAndSettle();

    expect(find.text('계정을 삭제할까요?'), findsOneWidget);
    expect(accountDeletionButton, findsOneWidget);
  });

  testWidgets('한 번 막혔던 뒤 다시 계정 삭제를 진행하는 동안 지난 막힘 안내로 돌아가지 않는다', (tester) async {
    final harness = MyPageHarness(
      user: fakeUser,
      initialLocation: SCRoute.account.fullPath,
    );
    when(() => harness.authUseCase.findStoresBlockingDeletion())
        .thenAnswer((_) async => right([]));
    when(() => harness.authUseCase.delete()).thenAnswer(
      (_) async => left(
        StoreAdminHandoverRequiredException(
          stores: blockingStores,
          message: '다른 멤버가 있는 관리자 점포',
        ),
      ),
    );

    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    await tester.tap(accountDeletionButton);
    await tester.pumpAndSettle();
    await tester.tap(accountDeletionButton);
    await tester.pumpAndSettle();
    expect(find.text('계정을 삭제하기 전에'), findsOneWidget);

    // 계정 화면으로 돌아가 다시 연다. 그 사이 막던 점포는 정리됐다
    GoRouter.of(tester.element(find.text('계정을 삭제하기 전에'))).pop();
    await tester.pumpAndSettle();
    final deletion = Completer<Either<Exception, void>>();
    when(() => harness.authUseCase.delete()).thenAnswer((_) => deletion.future);
    await tester.tap(accountDeletionButton);
    await tester.pumpAndSettle();
    await tester.tap(accountDeletionButton);
    await tester.pump();

    expect(find.text('계정을 삭제할까요?'), findsOneWidget);
    expect(find.text('계정을 삭제하기 전에'), findsNothing);

    deletion.complete(right(null));
    await tester.pumpAndSettle();
  });

  testWidgets('계정 삭제 확인 뒤 그 사이 멤버가 늘어 막히면 오류 대신 막힌 점포를 안내한다', (tester) async {
    final harness = MyPageHarness(
      user: fakeUser,
      initialLocation: SCRoute.account.fullPath,
    );
    when(() => harness.authUseCase.findStoresBlockingDeletion())
        .thenAnswer((_) async => right([]));
    when(() => harness.authUseCase.delete()).thenAnswer(
      (_) async => left(
        StoreAdminHandoverRequiredException(
          stores: blockingStores,
          message: '다른 멤버가 있는 관리자 점포',
        ),
      ),
    );

    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    await tester.tap(accountDeletionButton);
    await tester.pumpAndSettle();
    await tester.tap(accountDeletionButton);
    await tester.pumpAndSettle();

    expect(find.text('계정을 삭제하기 전에'), findsOneWidget);
    expect(find.text('테스트 점포'), findsOneWidget);
    expect(find.text('오류'), findsNothing);
  });

  testWidgets('막는 점포를 확인하지 못하면 오류를 알리고 계정 삭제 화면을 열지 않는다', (tester) async {
    final harness = MyPageHarness(
      user: fakeUser,
      initialLocation: SCRoute.account.fullPath,
    );
    when(() => harness.authUseCase.findStoresBlockingDeletion())
        .thenAnswer((_) async => left(Exception('네트워크 오류')));

    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    await tester.tap(accountDeletionButton);
    await tester.pumpAndSettle();

    expect(find.text('오류'), findsOneWidget);
    expect(find.text('계정을 삭제할까요?'), findsNothing);
    expect(find.text('계정을 삭제하기 전에'), findsNothing);
  });
}
