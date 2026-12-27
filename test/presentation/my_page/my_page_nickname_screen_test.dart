import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/domain/use_cases/user_use_case_provider.dart';
import 'package:studio_chance/presentation/my_page/screens/my_page_screen.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

import '../../helpers/fake_entities.dart';
import '../../helpers/mocks.dart';

void main() {
  late MockUserUseCase mockUserUseCase;
  late int userReadCount;

  setUp(() {
    mockUserUseCase = MockUserUseCase();
    userReadCount = 0;
    when(() => mockUserUseCase.getCurrentUser())
        .thenAnswer((_) async => right(fakeUser));
  });

  Widget wrap() {
    final router = GoRouter(
      initialLocation: '/my-page/nickname',
      routes: [
        GoRoute(
          path: '/my-page',
          builder: (_, _) => Scaffold(
            body: Consumer(
              builder: (_, ref, _) {
                ref.watch(currentUserProvider);
                return const Text('마이페이지 본문');
              },
            ),
          ),
          routes: [
            GoRoute(
              path: 'nickname',
              builder: (_, _) => const MyPageNicknameScreen(),
            ),
          ],
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async {
          userReadCount++;
          return fakeUser;
        }),
        userUseCaseProvider.overrideWith((ref) => mockUserUseCase),
      ],
      child: MaterialApp.router(routerConfig: router),
    );
  }

  testWidgets('닉네임을 저장하면 마이페이지로 돌아간다', (tester) async {
    // 실제 Firestore 쓰기처럼 시간이 걸리는 동안 화면이 컨트롤러를 붙잡고 있어야 한다.
    when(
      () => mockUserUseCase.updateUser(
        uid: any(named: 'uid'),
        nickname: any(named: 'nickname'),
      ),
    ).thenAnswer(
      (_) => Future.delayed(
        const Duration(milliseconds: 100),
        () => right<Exception, void>(null),
      ),
    );

    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();

    verify(
      () => mockUserUseCase.updateUser(
        uid: fakeUser.id,
        nickname: fakeUser.nickname,
      ),
    ).called(1);
    expect(find.text('마이페이지 본문'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  /// 끝낼 때까지 저장이 이어지게 한다
  Completer<Either<Exception, void>> holdSave() {
    final saving = Completer<Either<Exception, void>>();
    when(
      () => mockUserUseCase.updateUser(
        uid: any(named: 'uid'),
        nickname: any(named: 'nickname'),
      ),
    ).thenAnswer((_) => saving.future);
    return saving;
  }

  testWidgets('완료를 연달아 눌러도 한 번만 저장하고 한 번만 돌아간다', (tester) async {
    final saving = holdSave();
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.text('완료'));
    await tester.tap(find.text('완료'));
    await tester.pump();
    await tester.tap(find.text('완료'));
    await tester.pump();
    saving.complete(right(null));
    await tester.pumpAndSettle();

    verify(
      () => mockUserUseCase.updateUser(
        uid: any(named: 'uid'),
        nickname: any(named: 'nickname'),
      ),
    ).called(1);
    expect(find.text('마이페이지 본문'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('저장하는 동안 화면을 떠나도 저장을 마치고 사용자 정보를 다시 읽는다', (tester) async {
    final saving = holdSave();
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();
    await tester.tap(find.text('완료'));
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('마이페이지 본문'), findsOneWidget);
    final readBefore = userReadCount;
    saving.complete(right(null));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(userReadCount, readBefore + 1);
    expect(find.text('마이페이지 본문'), findsOneWidget);
  });

  // 닫히는 애니메이션이 끝날 때까지 화면은 mounted다. 이때 또 닫으면 아래 화면까지 닫힌다
  testWidgets('뒤로 가는 도중에 저장이 끝나도 화면을 한 번 더 닫지 않는다', (tester) async {
    final saving = holdSave();
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();
    await tester.tap(find.text('완료'));
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 50));
    saving.complete(right(null));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('마이페이지 본문'), findsOneWidget);
  });
}
