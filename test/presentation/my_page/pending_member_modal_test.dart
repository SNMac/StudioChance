import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/domain/entities/invite_info.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/entities/store_member_info.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/server_clock_offset_provider.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';
import 'package:studio_chance/presentation/my_page/widgets/pending_member_modal.dart';

import '../../helpers/fake_entities.dart';
import '../../helpers/mocks.dart';

Store storeWithWaiting(List<StoreMemberInfo> waiting) =>
    fakeStore.copyWith(waitingMemberInfos: waiting);

Widget wrap(Widget child, {required Store store}) {
  return ProviderScope(
    overrides: [
      storeDetailProvider(store.id).overrideWith((ref) async => store),
    ],
    child: MaterialApp(
      home: Scaffold(body: LayoutBuilder(builder: (_, constraints) => child)),
    ),
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(UserRole.staff);
  });

  testWidgets('대기 중인 신청자의 닉네임과 신청 역할을 보여준다', (tester) async {
    final store = storeWithWaiting([
      StoreMemberInfo(
        user: fakeUser.copyWith(id: 'applicant-1', nickname: '홍길동'),
        role: UserRole.staff,
      ),
    ]);

    await tester.pumpWidget(
      wrap(
        PendingMemberModal(storeId: store.id, maxAvailableHeight: 600),
        store: store,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('홍길동'), findsOneWidget);
    expect(find.text(UserRole.staff.displayName), findsOneWidget);
  });

  testWidgets('로딩 중에는 "대기 중인 가입 신청이 없습니다" 문구를 보여주지 않는다', (tester) async {
    final store = storeWithWaiting([]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // 완료되지 않는 Future로 AsyncLoading 상태를 고정한다.
          storeDetailProvider(store.id)
              .overrideWith((ref) => Completer<Store?>().future),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: LayoutBuilder(
              builder: (_, constraints) => PendingMemberModal(
                storeId: store.id,
                maxAvailableHeight: 600,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('대기 중인 가입 신청이 없습니다'), findsNothing);
  });

  testWidgets('대기자가 없으면 안내 문구를 보여준다', (tester) async {
    final store = storeWithWaiting([]);

    await tester.pumpWidget(
      wrap(
        PendingMemberModal(storeId: store.id, maxAvailableHeight: 600),
        store: store,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('대기 중인 가입 신청이 없습니다'), findsOneWidget);
  });

  testWidgets('닉네임이 없으면 이름으로 대체 표시한다', (tester) async {
    final store = storeWithWaiting([
      StoreMemberInfo(
        user: fakeUser.copyWith(id: 'applicant-2', nickname: null, name: '김철수'),
        role: UserRole.viewer,
      ),
    ]);

    await tester.pumpWidget(
      wrap(
        PendingMemberModal(storeId: store.id, maxAvailableHeight: 600),
        store: store,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('김철수'), findsOneWidget);
  });

  // =========================================================================
  // 승인·거절
  // =========================================================================

  /// 신청자 둘(홍길동·김철수)이 있는 모달을 띄운다. [readStore]는 점포를 읽을 때마다 불린다.
  ///
  /// showCustomAlertDialog의 확인 버튼은 go_router의 context.pop()을 사용하므로
  /// (custom_alert_dialog.dart) 순수 MaterialApp이 아닌 GoRouter 하네스가 필요하다.
  Future<void> pumpWithApplicants(
    WidgetTester tester,
    MockStoreUseCase mockStoreUseCase, {
    Future<Store?> Function(Store store)? readStore,
  }) async {
    final store = storeWithWaiting([
      StoreMemberInfo(
        user: fakeUser.copyWith(id: 'applicant-1', nickname: '홍길동'),
        role: UserRole.staff,
      ),
      StoreMemberInfo(
        user: fakeUser.copyWith(id: 'applicant-2', nickname: '김철수'),
        role: UserRole.viewer,
      ),
    ]);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: PendingMemberModal(
              storeId: store.id,
              maxAvailableHeight: 600,
            ),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeDetailProvider(store.id).overrideWith(
            (ref) => readStore == null ? Future.value(store) : readStore(store),
          ),
          storeUseCaseProvider.overrideWith((ref) => mockStoreUseCase),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// 로딩 인디케이터는 멈추지 않아 pumpAndSettle이 끝나지 않는다. 창이 여닫히는 시간만 보낸다
  Future<void> pumpDialog(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  /// [index]번째 신청의 [label] 버튼을 누르고 확인 창에서 [confirmLabel]을 누른다
  Future<void> tapAndConfirm(
    WidgetTester tester,
    String label, {
    required int index,
    String confirmLabel = '확인',
  }) async {
    await tester.tap(find.text(label).at(index));
    await pumpDialog(tester);
    await tester.tap(find.text(confirmLabel).last);
    await pumpDialog(tester);
  }

  /// 승인을 [results]의 신청자별 결과가 나올 때까지 붙잡아 둔다
  void holdApprovals(
    MockStoreUseCase mockStoreUseCase,
    Map<String, Completer<Either<Exception, void>>> results,
  ) {
    when(
      () => mockStoreUseCase.approveMember(
        storeId: any(named: 'storeId'),
        targetUid: any(named: 'targetUid'),
        role: any(named: 'role'),
      ),
    ).thenAnswer(
      (invocation) =>
          results[invocation.namedArguments[#targetUid] as String]!.future,
    );
  }

  testWidgets('처리 중인 신청은 다시 누를 수 없고, 실패하면 다시 누를 수 있다', (tester) async {
    final mockStoreUseCase = MockStoreUseCase();
    final result = Completer<Either<Exception, void>>();
    holdApprovals(mockStoreUseCase, {'applicant-1': result});
    await pumpWithApplicants(tester, mockStoreUseCase);

    await tapAndConfirm(tester, '승인', index: 0);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    for (final label in ['승인', '거절']) {
      await tester.tap(find.text(label).first, warnIfMissed: false);
      await pumpDialog(tester);
      expect(find.text('취소'), findsNothing, reason: '$label 확인 창이 떴다');
    }

    result.complete(left(Exception('테스트 예외')));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.text('승인').first);
    await tester.pumpAndSettle();
    expect(find.text('홍길동 님을 승인할까요?'), findsOneWidget);

    verify(
      () => mockStoreUseCase.approveMember(
        storeId: any(named: 'storeId'),
        targetUid: any(named: 'targetUid'),
        role: any(named: 'role'),
      ),
    ).called(1);
  });

  testWidgets('한 신청을 처리하는 동안 다른 신청을 승인하거나 거절할 수 있다', (tester) async {
    final mockStoreUseCase = MockStoreUseCase();
    final approval = Completer<Either<Exception, void>>();
    final rejection = Completer<Either<Exception, void>>();
    holdApprovals(mockStoreUseCase, {'applicant-1': approval});
    when(
      () => mockStoreUseCase.removeMember(
        storeId: any(named: 'storeId'),
        targetUid: any(named: 'targetUid'),
      ),
    ).thenAnswer((_) => rejection.future);
    await pumpWithApplicants(tester, mockStoreUseCase);

    await tapAndConfirm(tester, '승인', index: 0);
    await tapAndConfirm(tester, '거절', index: 1, confirmLabel: '거절');

    expect(find.byType(CircularProgressIndicator), findsNWidgets(2));
    verify(
      () => mockStoreUseCase.removeMember(
        storeId: any(named: 'storeId'),
        targetUid: 'applicant-2',
      ),
    ).called(1);

    // 먼저 끝난 쪽만 처리 중 표시가 풀린다
    rejection.complete(left(Exception('테스트 예외')));
    await pumpDialog(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    approval.complete(right(null));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('승인한 뒤 명단을 다시 읽는 동안에도 그 신청을 누를 수 없다', (tester) async {
    final mockStoreUseCase = MockStoreUseCase();
    final result = Completer<Either<Exception, void>>();
    holdApprovals(mockStoreUseCase, {'applicant-1': result});
    final refetch = Completer<void>();
    await pumpWithApplicants(
      tester,
      mockStoreUseCase,
      readStore: (store) async {
        if (!result.isCompleted) return store;
        await refetch.future;
        return store.copyWith(
          waitingMemberInfos: store.waitingMemberInfos.sublist(1),
        );
      },
    );

    await tapAndConfirm(tester, '승인', index: 0);
    result.complete(right(null));
    await pumpDialog(tester);

    expect(find.text('홍길동'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('승인').first, warnIfMissed: false);
    await pumpDialog(tester);
    expect(find.text('취소'), findsNothing);

    refetch.complete();
    await tester.pumpAndSettle();
    expect(find.text('홍길동'), findsNothing);
    expect(find.text('김철수'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  // =========================================================================
  // 초대 코드 발급
  // =========================================================================

  /// 초대 코드 섹션이 든 모달을 띄운다. 발급은 UseCase를 직접 부르므로
  /// storeUseCaseProvider까지 오버라이드해야 한다.
  Future<Store> pumpWithInviteMock(
    WidgetTester tester,
    MockStoreUseCase mockStoreUseCase,
  ) async {
    final store = storeWithWaiting([]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeDetailProvider(store.id).overrideWith((ref) async => store),
          storeUseCaseProvider.overrideWith((ref) => mockStoreUseCase),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: LayoutBuilder(
              builder: (_, constraints) => PendingMemberModal(
                storeId: store.id,
                maxAvailableHeight: 600,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return store;
  }

  testWidgets('발급 버튼을 누르면 UseCase를 호출하고, 재조회된 점포의 코드를 보여준다', (tester) async {
    // 발급된 코드는 컨트롤러가 아니라 점포 문서를 통해 화면에 도달한다.
    final storeWithoutCode = storeWithWaiting([]);
    final storeWithCode = storeWithoutCode.copyWith(
      inviteInfo: InviteInfo(inviteCode: 'A7K2P9', createdAt: DateTime.now()),
    );
    var issued = false;

    final mockStoreUseCase = MockStoreUseCase();
    when(
      () => mockStoreUseCase.issueInviteCode(
        any(),
        forceRegenerate: any(named: 'forceRegenerate'),
      ),
    ).thenAnswer((_) async {
      issued = true;
      return right(const InviteInfo(inviteCode: 'A7K2P9'));
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeDetailProvider(storeWithoutCode.id).overrideWith(
            (ref) async => issued ? storeWithCode : storeWithoutCode,
          ),
          storeUseCaseProvider.overrideWith((ref) => mockStoreUseCase),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: LayoutBuilder(
              builder: (_, constraints) => PendingMemberModal(
                storeId: storeWithoutCode.id,
                maxAvailableHeight: 600,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('A7K2P9'), findsNothing);

    await tester.tap(find.text('발급'));
    await tester.pumpAndSettle();

    expect(find.text('A7K2P9'), findsOneWidget);
    verify(
      () => mockStoreUseCase.issueInviteCode(
        storeWithoutCode.id,
        forceRegenerate: false,
      ),
    ).called(1);
  });

  testWidgets('발급 처리 중에는 버튼이 비활성화되어 중복 발급을 막는다', (tester) async {
    final mockStoreUseCase = MockStoreUseCase();
    final completer = Completer<Either<Exception, InviteInfo>>();
    when(
      () => mockStoreUseCase.issueInviteCode(
        any(),
        forceRegenerate: any(named: 'forceRegenerate'),
      ),
    ).thenAnswer((_) => completer.future);

    await pumpWithInviteMock(tester, mockStoreUseCase);

    await tester.tap(find.text('발급'));
    await tester.pump();

    // 처리 중 다시 탭해도 호출이 늘지 않는다
    await tester.tap(find.text('발급'), warnIfMissed: false);
    await tester.pump();

    completer.complete(right(const InviteInfo(inviteCode: 'A7K2P9')));
    await tester.pumpAndSettle();

    verify(
      () => mockStoreUseCase.issueInviteCode(
        any(),
        forceRegenerate: any(named: 'forceRegenerate'),
      ),
    ).called(1);
  });

  testWidgets('재발급을 확인하면 forceRegenerate로 다시 발급한다', (tester) async {
    final store = storeWithWaiting([]).copyWith(
      inviteInfo: InviteInfo(inviteCode: 'A7K2P9', createdAt: DateTime.now()),
    );

    final mockStoreUseCase = MockStoreUseCase();
    when(
      () => mockStoreUseCase.issueInviteCode(
        any(),
        forceRegenerate: any(named: 'forceRegenerate'),
      ),
    ).thenAnswer((_) async => right(const InviteInfo(inviteCode: 'Z5ESBX')));

    // showCustomAlertDialog의 확인 버튼이 go_router의 context.pop()을 쓰므로
    // 순수 MaterialApp이 아닌 GoRouter 하네스가 필요하다.
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: LayoutBuilder(
              builder: (_, constraints) => PendingMemberModal(
                storeId: store.id,
                maxAvailableHeight: 600,
              ),
            ),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeDetailProvider(store.id).overrideWith((ref) async => store),
          storeUseCaseProvider.overrideWith((ref) => mockStoreUseCase),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    // 확인 다이얼로그의 버튼도 '재발급'이라 아이콘은 tooltip으로 찾는다.
    await tester.tap(find.byTooltip('재발급'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('재발급'));
    await tester.pumpAndSettle();

    verify(
      () => mockStoreUseCase.issueInviteCode(store.id, forceRegenerate: true),
    ).called(1);
  });

  testWidgets('재조회가 끝나기 전에는 발급 버튼이 다시 열리지 않는다', (tester) async {
    // 발급이 끝나도 코드는 점포 재조회를 거쳐야 화면에 나타난다. 그 사이
    // 버튼이 다시 활성화되면, 관리자가 이미 복사·공유한 코드를 덮어쓰는
    // 두 번째 발급이 일어난다.
    final store = storeWithWaiting([]);
    final blockedRefetch = Completer<Store?>();
    // 모달은 열릴 때 최신 명단을 위해 한 번 더 조회하므로, 조회 횟수가 아니라
    // '발급을 눌렀는지'로 붙잡을 시점을 정한다.
    var blockRefetch = false;

    final mockStoreUseCase = MockStoreUseCase();
    when(
      () => mockStoreUseCase.issueInviteCode(
        any(),
        forceRegenerate: any(named: 'forceRegenerate'),
      ),
    ).thenAnswer((_) async => right(const InviteInfo(inviteCode: 'A7K2P9')));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeDetailProvider(store.id).overrideWith((ref) {
            // 발급 후 재조회만 붙잡아 그 창을 재현한다.
            return blockRefetch ? blockedRefetch.future : Future.value(store);
          }),
          storeUseCaseProvider.overrideWith((ref) => mockStoreUseCase),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: LayoutBuilder(
              builder: (_, constraints) => PendingMemberModal(
                storeId: store.id,
                maxAvailableHeight: 600,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    blockRefetch = true;
    await tester.tap(find.text('발급'));
    await tester.pumpAndSettle();

    // 컨트롤러는 끝났지만 재조회가 진행 중이라 코드는 아직 화면에 없다.
    expect(find.text('발급'), findsOneWidget);
    expect(find.text('A7K2P9'), findsNothing);

    await tester.tap(find.text('발급'), warnIfMissed: false);
    await tester.pumpAndSettle();

    verify(
      () => mockStoreUseCase.issueInviteCode(
        any(),
        forceRegenerate: any(named: 'forceRegenerate'),
      ),
    ).called(1);

    blockedRefetch.complete(store);
    await tester.pumpAndSettle();
  });

  /// 저장된 초대 코드를 가진 점포로 모달을 띄운다.
  ///
  /// [clockOffset]은 서버 시각에서 기기 시각을 뺀 값이다.
  Future<void> pumpWithSavedInvite(
    WidgetTester tester,
    Store store, {
    Duration clockOffset = Duration.zero,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeDetailProvider(store.id).overrideWith((ref) async => store),
          serverClockOffsetProvider.overrideWith((ref) async => clockOffset),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: LayoutBuilder(
              builder: (_, constraints) => PendingMemberModal(
                storeId: store.id,
                maxAvailableHeight: 600,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('저장된 코드의 유효 기간이 남았으면 열자마자 보여준다', (tester) async {
    final store = storeWithWaiting([]).copyWith(
      inviteInfo: InviteInfo(
        inviteCode: 'A7K2P9',
        createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
      ),
    );

    await pumpWithSavedInvite(tester, store);

    expect(find.text('A7K2P9'), findsOneWidget);
    expect(find.text('발급'), findsNothing);
  });

  testWidgets('저장된 코드가 만료됐으면 발급 상태로 시작한다', (tester) async {
    final store = storeWithWaiting([]).copyWith(
      inviteInfo: InviteInfo(
        inviteCode: 'A7K2P9',
        createdAt: DateTime.now().subtract(
          const Duration(minutes: storeInviteCodeAvailableMin + 1),
        ),
      ),
    );

    await pumpWithSavedInvite(tester, store);

    expect(find.text('A7K2P9'), findsNothing);
    expect(find.text('발급'), findsOneWidget);
  });

  testWidgets('기기 시계로는 유효해도 서버 시각 기준으로 만료됐으면 발급 상태로 시작한다', (tester) async {
    final store = storeWithWaiting([]).copyWith(
      inviteInfo: InviteInfo(
        inviteCode: 'A7K2P9',
        createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
      ),
    );

    // 기기 시계가 서버보다 늦다
    await pumpWithSavedInvite(
      tester,
      store,
      clockOffset: const Duration(minutes: storeInviteCodeAvailableMin),
    );

    expect(find.text('A7K2P9'), findsNothing);
    expect(find.text('발급'), findsOneWidget);
  });

  testWidgets('기기 시계로는 만료됐어도 서버 시각 기준으로 유효하면 코드를 보여준다', (tester) async {
    final store = storeWithWaiting([]).copyWith(
      inviteInfo: InviteInfo(
        inviteCode: 'A7K2P9',
        createdAt: DateTime.now().subtract(
          const Duration(minutes: storeInviteCodeAvailableMin + 1),
        ),
      ),
    );

    // 기기 시계가 서버보다 빠르다
    await pumpWithSavedInvite(
      tester,
      store,
      clockOffset: const Duration(minutes: -5),
    );

    expect(find.text('A7K2P9'), findsOneWidget);
    expect(find.text('발급'), findsNothing);
  });

  testWidgets('createdAt을 모르는 저장된 코드는 만료를 판단할 수 없어 숨긴다', (tester) async {
    final store = storeWithWaiting([])
        .copyWith(inviteInfo: const InviteInfo(inviteCode: 'A7K2P9'));

    await pumpWithSavedInvite(tester, store);

    expect(find.text('A7K2P9'), findsNothing);
    expect(find.text('발급'), findsOneWidget);
  });

  testWidgets('모달을 열면 캐시된 값에 의존하지 않고 점포를 다시 조회한다', (tester) async {
    // 마이페이지의 대기 인원 배지가 storeDetailProvider를 계속 watch하고 있어,
    // 무효화하지 않으면 다른 기기에서 들어온 신청이 명단에 보이지 않는다.
    var fetchCount = 0;
    final store = storeWithWaiting([]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeDetailProvider(store.id).overrideWith((ref) async {
            fetchCount++;
            return store;
          }),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: LayoutBuilder(
              builder: (_, constraints) => PendingMemberModal(
                storeId: store.id,
                maxAvailableHeight: 600,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(fetchCount, 2, reason: '모달을 열 때마다 최신 명단을 다시 조회해야 한다');
  });
}
