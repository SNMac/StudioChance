import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/entities/store_member_info.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/text_action_button.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';

import '../../helpers/fake_entities.dart';
import 'my_page_test_harness.dart';

const _location = '/my-page/store/store-123';

User _userWithRole(UserRole role, {DateTime? deletedAt}) => fakeUser.copyWith(
  storeInfos: [
    fakeUser.storeInfos.first.copyWith(role: role, deletedAt: deletedAt),
  ],
);

final _staff = fakeUser.copyWith(id: 'staff-1', nickname: '김스태프');
final _admin = fakeUser.copyWith(id: 'admin-1', nickname: '이관리');

void main() {
  setUpAll(() {
    registerFallbackValue(UserRole.staff);
    registerFallbackValue(StoreColor.red);
  });

  /// 나(관리자) + 김스태프
  final adminStore = fakeStore.copyWith(
    memberInfos: [
      StoreMemberInfo(user: fakeUser, role: UserRole.admin),
      StoreMemberInfo(user: _staff, role: UserRole.staff),
    ],
  );

  /// 이관리(관리자) + 나(스태프) + 김스태프
  final staffStore = fakeStore.copyWith(
    memberInfos: [
      StoreMemberInfo(user: _admin, role: UserRole.admin),
      StoreMemberInfo(user: fakeUser, role: UserRole.staff),
      StoreMemberInfo(user: _staff, role: UserRole.staff),
    ],
  );

  Future<MyPageHarness> pumpDetail(
    WidgetTester tester, {
    required UserRole myRole,
    DateTime? deletedAt,
    Store? store,
  }) async {
    final harness = MyPageHarness(
      user: _userWithRole(myRole, deletedAt: deletedAt),
      initialLocation: _location,
    );
    when(() => harness.storeUseCase.getStore(any())).thenAnswer(
      (_) async =>
          right(store ?? (myRole == UserRole.admin ? adminStore : staffStore)),
    );

    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    return harness;
  }

  /// 멤버 행을 탭해도 멤버 화면이 열리지 않는다.
  ///
  /// 멤버 화면은 관리할 수 없는 멤버면 '추방' 대신 볼 수 없다고 알리므로 '추방'만 보면 열렸는지 알 수 없다
  Future<void> expectMemberRowInactive(WidgetTester tester, String name) async {
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();

    expect(find.text('이 멤버를 볼 수 없습니다'), findsNothing);
    expect(find.text('추방'), findsNothing);
    expect(find.text('내 설정'), findsOneWidget);
  }

  // 이전 값을 버리면 추방된 것처럼 보인다
  testWidgets('사용자 정보를 다시 읽지 못해도 점포 상세와 마이페이지를 그대로 보여준다', (tester) async {
    final harness = await pumpDetail(tester, myRole: UserRole.admin);

    harness.userError = UserNetworkException(message: '오프라인');
    ProviderScope.containerOf(tester.element(find.text('점포 삭제')))
        .invalidate(currentUserProvider);
    // 자동 재시도가 모두 끝난 뒤까지 본다
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('점포 삭제'), findsOneWidget);
    }

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text(fakeUser.nickname!), findsOneWidget);
    expect(find.text(fakeUser.storeInfos.first.displayName), findsOneWidget);
  });

  group('역할별 구성', () {
    testWidgets('관리자는 점포 관리 항목과 관리자 위임·점포 삭제를 보고, 나가기는 없다', (tester) async {
      await pumpDetail(tester, myRole: UserRole.admin);

      expect(find.text('점포 정보 수정'), findsOneWidget);
      expect(find.text('승인 대기'), findsOneWidget);
      expect(find.text('관리자 위임'), findsOneWidget);
      expect(find.text('점포 삭제'), findsOneWidget);
      expect(find.text('점포 나가기'), findsNothing);
    });

    testWidgets('다른 멤버가 없으면 관리자 위임을 보여주지 않는다', (tester) async {
      final harness = MyPageHarness(user: fakeUser, initialLocation: _location);
      when(() => harness.storeUseCase.getStore(any())).thenAnswer(
        (_) async => right(
          fakeStore.copyWith(
            memberInfos: [
              StoreMemberInfo(user: fakeUser, role: UserRole.admin),
            ],
          ),
        ),
      );

      await tester.pumpWidget(harness.build());
      await tester.pumpAndSettle();

      expect(find.text('관리자 위임'), findsNothing);
      expect(find.text('점포 삭제'), findsOneWidget);
    });

    testWidgets('스태프는 점포 나가기만 보고, 멤버 행을 탭해도 아무 동작도 하지 않는다', (tester) async {
      await pumpDetail(tester, myRole: UserRole.staff);

      expect(find.text('점포 나가기'), findsOneWidget);
      expect(find.text('점포 정보 수정'), findsNothing);
      expect(find.text('점포 삭제'), findsNothing);

      await expectMemberRowInactive(tester, '김스태프');
    });
  });

  group('멤버 관리 (관리자)', () {
    void stubChangeRole(
      MyPageHarness harness,
      Future<Either<Exception, void>> Function() result,
    ) {
      when(
        () => harness.storeUseCase.updateMemberRole(
          storeId: any(named: 'storeId'),
          targetUid: any(named: 'targetUid'),
          newRole: any(named: 'newRole'),
        ),
      ).thenAnswer((_) => result());
    }

    testWidgets('멤버 화면에서 뷰어를 고르면 확인 없이 저장하고 점포 상세로 돌아간다', (tester) async {
      final harness = await pumpDetail(tester, myRole: UserRole.admin);
      stubChangeRole(harness, () async => right(null));

      await tester.tap(find.text('김스태프'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('뷰어'));
      await tester.pumpAndSettle();

      verify(
        () => harness.storeUseCase.updateMemberRole(
          storeId: 'store-123',
          targetUid: 'staff-1',
          newRole: UserRole.viewer,
        ),
      ).called(1);
      expect(find.text('점포 정보 수정'), findsOneWidget);
    });

    testWidgets('지금 역할을 다시 고르면 저장하지 않고 점포 상세로 돌아간다', (tester) async {
      final harness = await pumpDetail(tester, myRole: UserRole.admin);

      await tester.tap(find.text('김스태프'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('스태프'));
      await tester.pumpAndSettle();

      verifyNever(
        () => harness.storeUseCase.updateMemberRole(
          storeId: any(named: 'storeId'),
          targetUid: any(named: 'targetUid'),
          newRole: any(named: 'newRole'),
        ),
      );
      expect(find.text('점포 정보 수정'), findsOneWidget);
    });

    testWidgets('역할 변경에 실패하면 멤버 화면에 머물고 오류를 알린다', (tester) async {
      final harness = await pumpDetail(tester, myRole: UserRole.admin);
      stubChangeRole(
        harness,
        () async => left(StoreNetworkException(message: '네트워크 오류')),
      );

      await tester.tap(find.text('김스태프'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('뷰어'));
      await tester.pumpAndSettle();

      expect(find.text('네트워크 에러가 발생했습니다'), findsOneWidget);
      expect(find.text('추방'), findsOneWidget);
    });

    testWidgets('역할을 저장하는 동안 뒤로 가도 점포 상세는 닫히지 않는다', (tester) async {
      final harness = await pumpDetail(tester, myRole: UserRole.admin);
      final saving = Completer<Either<Exception, void>>();
      stubChangeRole(harness, () => saving.future);
      await tester.tap(find.text('김스태프'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('뷰어'));
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 50));
      saving.complete(right(null));
      await tester.pumpAndSettle();

      expect(find.text('점포 정보 수정'), findsOneWidget);
    });

    testWidgets('추방은 확인을 받은 뒤에 하고 점포 상세로 돌아간다', (tester) async {
      final harness = await pumpDetail(tester, myRole: UserRole.admin);
      when(
        () => harness.storeUseCase.removeMember(
          storeId: any(named: 'storeId'),
          targetUid: any(named: 'targetUid'),
        ),
      ).thenAnswer((_) async => right(null));

      await tester.tap(find.text('김스태프'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('추방'));
      await tester.pumpAndSettle();

      verifyNever(
        () => harness.storeUseCase.removeMember(
          storeId: any(named: 'storeId'),
          targetUid: any(named: 'targetUid'),
        ),
      );

      // 다이얼로그의 확인 버튼도 '추방'이다
      await tester.tap(find.text('추방').last);
      await tester.pumpAndSettle();

      verify(
        () => harness.storeUseCase.removeMember(
          storeId: 'store-123',
          targetUid: 'staff-1',
        ),
      ).called(1);
      expect(find.text('점포 정보 수정'), findsOneWidget);
    });

    testWidgets('내 행은 탭할 수 없다', (tester) async {
      // 점포 정보와 내 정보는 따로 읽어, 위임 직후에는 점포 정보에서만 먼저 스태프가 될 수 있다.
      // 내 역할이 관리자이면 관리자 행이라서 막힌 것과 구분되지 않는다
      await pumpDetail(tester, myRole: UserRole.admin, store: staffStore);

      await expectMemberRowInactive(tester, '닉네임 (나)');
    });

    testWidgets('이미 점포를 나간 멤버의 화면은 볼 수 없다고 알린다', (tester) async {
      final harness = MyPageHarness(
        user: _userWithRole(UserRole.admin),
        initialLocation: '$_location/member/left-1',
      );
      when(() => harness.storeUseCase.getStore(any()))
          .thenAnswer((_) async => right(adminStore));

      await tester.pumpWidget(harness.build());
      await tester.pumpAndSettle();

      expect(find.text('이 멤버를 볼 수 없습니다'), findsOneWidget);
      expect(find.text('추방'), findsNothing);
    });
  });

  group('관리자 위임', () {
    final delegateButton = find.widgetWithText(TextActionButton, '관리자 위임');

    testWidgets('새 관리자와 내 역할을 고르고 확인하면 위임하고 상세 화면으로 돌아간다', (tester) async {
      final harness = await pumpDetail(tester, myRole: UserRole.admin);
      when(
        () => harness.storeUseCase.delegateAdmin(
          storeId: any(named: 'storeId'),
          targetUid: any(named: 'targetUid'),
          previousAdminRole: any(named: 'previousAdminRole'),
        ),
      ).thenAnswer((_) async => right(null));

      await tester.tap(delegateButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('김스태프'));
      await tester.tap(find.text('뷰어'));
      await tester.pumpAndSettle();
      await tester.tap(delegateButton);
      await tester.pumpAndSettle();

      // 위임 후 내 역할은 사용자 정보를 다시 읽으면 바뀐다
      harness.user = _userWithRole(UserRole.viewer);
      await tester.tap(find.text('위임'));
      await tester.pumpAndSettle();

      verify(
        () => harness.storeUseCase.delegateAdmin(
          storeId: 'store-123',
          targetUid: 'staff-1',
          previousAdminRole: UserRole.viewer,
        ),
      ).called(1);
      // 상세 화면으로 돌아와 뷰어 기준으로 다시 그린다
      expect(find.text('점포 나가기'), findsOneWidget);
      expect(find.text('점포 삭제'), findsNothing);
    });

    testWidgets('새 관리자를 고르기 전에는 위임할 수 없다', (tester) async {
      await pumpDetail(tester, myRole: UserRole.admin);
      await tester.tap(delegateButton);
      await tester.pumpAndSettle();

      await tester.tap(delegateButton);
      await tester.pumpAndSettle();
      expect(find.text('위임'), findsNothing);

      await tester.tap(find.text('김스태프'));
      await tester.pumpAndSettle();
      await tester.tap(delegateButton);
      await tester.pumpAndSettle();
      expect(find.text('위임'), findsOneWidget);
    });
  });

  testWidgets('점포 나가기에 성공하면 마이페이지로 돌아간다', (tester) async {
    final harness = await pumpDetail(tester, myRole: UserRole.staff);
    when(() => harness.storeUseCase.leaveStore(any()))
        .thenAnswer((_) async => right(null));

    await tester.tap(find.text('점포 나가기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('나가기'));
    await tester.pumpAndSettle();

    verify(() => harness.storeUseCase.leaveStore('store-123')).called(1);
    expect(find.text('마이페이지'), findsWidgets);
  });

  testWidgets('점포에서 나가는 동안 화면을 떠나도 오류 없이 마치고 마이페이지에 머문다', (tester) async {
    final harness = await pumpDetail(tester, myRole: UserRole.staff);
    final leaving = Completer<Either<Exception, void>>();
    when(() => harness.storeUseCase.leaveStore(any()))
        .thenAnswer((_) => leaving.future);
    await tester.tap(find.text('점포 나가기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('나가기'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // 닫히는 애니메이션이 끝나기 전에 처리가 끝난다
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 50));
    harness.user = fakeUser.copyWith(storeInfos: []);
    leaving.complete(right(null));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('점포 추가'), findsOneWidget);
    // 사용자 정보를 다시 읽어 나간 점포가 목록에서 빠진다
    expect(find.text(fakeUser.storeInfos.first.name), findsNothing);
  });

  testWidgets('점포를 삭제하면 마이페이지로 돌아가고, 행에 남은 기간이 보인다', (tester) async {
    final harness = await pumpDetail(tester, myRole: UserRole.admin);
    when(() => harness.storeUseCase.softDeleteStore(any()))
        .thenAnswer((_) async => right(null));
    // 삭제하면 사용자 정보를 다시 읽는다
    harness.user = _userWithRole(UserRole.admin, deletedAt: DateTime.now());

    // 테스트 화면 높이에서는 맨 아래 버튼이 화면 밖에 있을 수 있다
    await tester.ensureVisible(find.text('점포 삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('점포 삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();

    verify(() => harness.storeUseCase.softDeleteStore('store-123')).called(1);
    expect(find.text('7일 후 삭제'), findsOneWidget);
    expect(find.text('점포 복구'), findsNothing);
  });

  group('삭제 예정 점포', () {
    testWidgets('관리자는 점포 복구·영구 삭제만 보고 점포 관리 항목은 숨긴다', (tester) async {
      await pumpDetail(
        tester,
        myRole: UserRole.admin,
        deletedAt: DateTime.now(),
      );

      expect(find.text('점포 복구'), findsOneWidget);
      expect(find.text('영구 삭제'), findsOneWidget);
      expect(find.text('점포 정보 수정'), findsNothing);
      expect(find.text('승인 대기'), findsNothing);
      expect(find.text('관리자 위임'), findsNothing);
      expect(find.text('점포 삭제'), findsNothing);
    });

    testWidgets('관리자도 멤버 행을 탭해 역할을 바꾸거나 추방하지 못한다', (tester) async {
      await pumpDetail(
        tester,
        myRole: UserRole.admin,
        deletedAt: DateTime.now(),
      );

      await expectMemberRowInactive(tester, '김스태프');
    });

    testWidgets('스태프는 점포 나가기를 계속 할 수 있다', (tester) async {
      await pumpDetail(
        tester,
        myRole: UserRole.staff,
        deletedAt: DateTime.now(),
      );

      expect(find.text('점포 나가기'), findsOneWidget);
      expect(find.text('점포 복구'), findsNothing);
    });

    testWidgets('점포 복구는 확인 없이 바로 하고 원래 관리자 화면으로 다시 그린다', (tester) async {
      final harness = await pumpDetail(
        tester,
        myRole: UserRole.admin,
        deletedAt: DateTime.now(),
      );
      when(() => harness.storeUseCase.restoreStore(any()))
          .thenAnswer((_) async => right(null));
      harness.user = _userWithRole(UserRole.admin);

      await tester.tap(find.text('점포 복구'));
      await tester.pumpAndSettle();

      verify(() => harness.storeUseCase.restoreStore('store-123')).called(1);
      expect(find.text('점포 정보 수정'), findsOneWidget);
    });

    testWidgets('영구 삭제는 확인을 거치고, 성공하면 마이페이지로 돌아간다', (tester) async {
      final harness = await pumpDetail(
        tester,
        myRole: UserRole.admin,
        deletedAt: DateTime.now(),
      );
      when(() => harness.storeUseCase.permanentlyDeleteStore(any()))
          .thenAnswer((_) async => right(null));

      await tester.tap(find.text('영구 삭제'));
      await tester.pumpAndSettle();
      verifyNever(() => harness.storeUseCase.permanentlyDeleteStore(any()));
      // 다이얼로그의 확인 버튼 (화면의 같은 이름 버튼과 구분해 마지막 것을 누른다)
      await tester.tap(find.text('영구 삭제').last);
      await tester.pumpAndSettle();

      verify(() => harness.storeUseCase.permanentlyDeleteStore('store-123'))
          .called(1);
      expect(find.text('마이페이지'), findsWidgets);
    });
  });

  testWidgets('점포 삭제가 실패하면 상세 화면에 머물고 오류를 알린다', (tester) async {
    final harness = await pumpDetail(tester, myRole: UserRole.admin);
    when(
      () => harness.storeUseCase.softDeleteStore(any()),
    ).thenAnswer((_) async => left(StoreNetworkException(message: '네트워크 오류')));

    // 테스트 화면 높이에서는 맨 아래 버튼이 화면 밖에 있을 수 있다
    await tester.ensureVisible(find.text('점포 삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('점포 삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();

    verify(() => harness.storeUseCase.softDeleteStore('store-123')).called(1);
    expect(find.text('점포 정보 수정'), findsOneWidget);
    // 실패는 뒤에 깔린 마이페이지가 알린다 (AlertDialog.adaptive라 타입 대신 제목으로 확인)
    expect(find.text('네트워크 에러가 발생했습니다'), findsOneWidget);
  });

  group('내 설정', () {
    testWidgets('점포 색상을 고르면 저장하고 바로 상세 화면으로 돌아간다', (tester) async {
      final harness = await pumpDetail(tester, myRole: UserRole.staff);
      when(
        () => harness.userUseCase.updateStoreInfo(
          uid: any(named: 'uid'),
          storeId: any(named: 'storeId'),
          color: any(named: 'color'),
        ),
      ).thenAnswer((_) async => right(null));

      await tester.tap(find.text('점포 색상'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('파란색'));
      await tester.pumpAndSettle();

      verify(
        () => harness.userUseCase.updateStoreInfo(
          uid: 'user-123',
          storeId: 'store-123',
          color: StoreColor.blue,
        ),
      ).called(1);
      expect(find.text('점포 나가기'), findsOneWidget);
    });

    // 색상 화면은 고르면 바로 닫혀, 저장 중에 다시 고른 색은 저장되지 않아도 알 수 없다
    testWidgets('점포 색상을 저장하는 동안에는 색상 화면을 다시 열 수 없다', (tester) async {
      final harness = await pumpDetail(tester, myRole: UserRole.staff);
      final saving = Completer<Either<Exception, void>>();
      when(
        () => harness.userUseCase.updateStoreInfo(
          uid: any(named: 'uid'),
          storeId: any(named: 'storeId'),
          color: any(named: 'color'),
        ),
      ).thenAnswer((_) => saving.future);
      await tester.tap(find.text('점포 색상'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('파란색'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('점포 색상'));
      await tester.pumpAndSettle();
      expect(find.text('색상 선택'), findsNothing);
      saving.complete(right(null));
      await tester.pumpAndSettle();

      await tester.tap(find.text('점포 색상'));
      await tester.pumpAndSettle();
      expect(find.text('색상 선택'), findsOneWidget);
    });

    testWidgets('점포 메모는 완료를 눌러야 저장한다', (tester) async {
      final harness = await pumpDetail(tester, myRole: UserRole.staff);
      when(
        () => harness.userUseCase.updateStoreInfo(
          uid: any(named: 'uid'),
          storeId: any(named: 'storeId'),
          memo: any(named: 'memo'),
        ),
      ).thenAnswer((_) async => right(null));

      await tester.tap(find.text('점포 메모'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '주차 2대');
      await tester.pump();

      verifyNever(
        () => harness.userUseCase.updateStoreInfo(
          uid: any(named: 'uid'),
          storeId: any(named: 'storeId'),
          memo: any(named: 'memo'),
        ),
      );

      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      verify(
        () => harness.userUseCase.updateStoreInfo(
          uid: 'user-123',
          storeId: 'store-123',
          memo: '주차 2대',
        ),
      ).called(1);
      expect(find.text('점포 나가기'), findsOneWidget);
    });

    for (final row in ['점포 별명', '점포 메모']) {
      testWidgets('$row 저장 중 뒤로 가는 도중에 저장이 끝나도 상세 화면은 닫히지 않는다', (tester) async {
        final harness = await pumpDetail(tester, myRole: UserRole.staff);
        final saving = Completer<Either<Exception, void>>();
        when(
          () => harness.userUseCase.updateStoreAlias(
            uid: any(named: 'uid'),
            storeId: any(named: 'storeId'),
            alias: any(named: 'alias'),
          ),
        ).thenAnswer((_) => saving.future);
        when(
          () => harness.userUseCase.updateStoreInfo(
            uid: any(named: 'uid'),
            storeId: any(named: 'storeId'),
            memo: any(named: 'memo'),
          ),
        ).thenAnswer((_) => saving.future);
        await tester.tap(find.text(row));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), '본점');
        await tester.tap(find.text('완료'));
        await tester.pump();

        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 50));
        saving.complete(right(null));
        await tester.pumpAndSettle();

        expect(find.text('점포 나가기'), findsOneWidget);
      });
    }

    testWidgets('삭제 예정 점포에서도 점포 별명을 고칠 수 있다', (tester) async {
      final harness = await pumpDetail(
        tester,
        myRole: UserRole.staff,
        deletedAt: DateTime.now(),
      );
      when(
        () => harness.userUseCase.updateStoreAlias(
          uid: any(named: 'uid'),
          storeId: any(named: 'storeId'),
          alias: any(named: 'alias'),
        ),
      ).thenAnswer((_) async => right(null));

      await tester.tap(find.text('점포 별명'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '본점');
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      verify(
        () => harness.userUseCase.updateStoreAlias(
          uid: 'user-123',
          storeId: 'store-123',
          alias: '본점',
        ),
      ).called(1);
      expect(find.text('점포 나가기'), findsOneWidget);
    });
  });

  testWidgets('점포 정보 수정은 새로 조회한 점포로 수정 화면을 연다', (tester) async {
    final harness = await pumpDetail(tester, myRole: UserRole.admin);
    // 상세 화면 캐시와 다른 최신 값 — 진입할 때 새로 조회했는지 구분한다
    when(() => harness.storeUseCase.getStoreForEdit(any()))
        .thenAnswer((_) async => right(adminStore.copyWith(address: '최신 주소')));

    await tester.tap(find.text('점포 정보 수정'));
    await tester.pumpAndSettle();

    expect(find.text('수정 화면: 최신 주소'), findsOneWidget);
  });

  group('점포를 불러오지 못하면', () {
    const failure = '멤버를 불러오지 못했습니다';

    /// [location]을 열고, 점포를 읽을 때마다 [read]의 결과를 돌려준다
    Future<MyPageHarness> pumpReading(
      WidgetTester tester,
      Either<Exception, Store?> Function() read, {
      String location = _location,
    }) async {
      final harness = MyPageHarness(
        user: _userWithRole(UserRole.admin),
        initialLocation: location,
      );
      when(() => harness.storeUseCase.getStore(any()))
          .thenAnswer((_) async => read());
      await tester.pumpWidget(harness.build());
      // 자동 재시도(200ms 뒤)를 시작하기 전이다
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 10));
      }
      return harness;
    }

    Either<Exception, Store?> offline() =>
        left(StoreNetworkException(message: '오프라인'));

    testWidgets('자동 재시도를 기다리지 않고 알리고, 승인 대기가 없는 것처럼 보이지 않는다', (tester) async {
      var read = offline;
      await pumpReading(tester, () => read());

      expect(find.text(failure), findsOneWidget);
      expect(find.text('0명'), findsNothing);

      read = () => right(adminStore);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text(failure), findsNothing);
      expect(find.text('김스태프'), findsOneWidget);
      expect(find.text('0명'), findsOneWidget);
    });

    for (final (name, location) in [
      ('점포 상세', _location),
      ('관리자 위임', '$_location/delegate'),
      ('멤버 화면', '$_location/member/staff-1'),
    ]) {
      testWidgets('$name에서 다시 시도할 수 있다', (tester) async {
        Either<Exception, Store?> Function() read = () =>
            left(StoreUnknownException(message: '서버 오류'));
        await pumpReading(tester, () => read(), location: location);
        await tester.pumpAndSettle();

        // 또 실패하면 다시 알린다
        await tester.tap(find.text('다시 시도'));
        await tester.pumpAndSettle();
        expect(find.text(failure), findsOneWidget);

        read = () => right(adminStore);
        await tester.tap(find.text('다시 시도'));
        await tester.pumpAndSettle();
        expect(find.text(failure), findsNothing);
        expect(find.text('김스태프'), findsOneWidget);
      });
    }

    testWidgets('이전에 읽은 점포가 있으면 그대로 보여준다', (tester) async {
      var read = () => right<Exception, Store?>(adminStore);
      await pumpReading(tester, () => read());
      await tester.pumpAndSettle();

      read = offline;
      ProviderScope.containerOf(tester.element(find.text('점포 삭제')))
          .invalidate(storeDetailProvider(fakeStore.id));
      // 자동 재시도가 모두 끝난 뒤까지 본다
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('김스태프'), findsOneWidget);
        expect(find.text('관리자 위임'), findsOneWidget);
      }
    });

    testWidgets('읽을 권한이 없어졌으면 다시 시도하지 않는다', (tester) async {
      final harness = await pumpReading(
        tester,
        () => left(StorePermissionDeniedException(message: '거부')),
      );
      await tester.pump(const Duration(seconds: 10));

      expect(find.text(failure), findsOneWidget);
      expect(find.text('다시 시도'), findsNothing);
      verify(() => harness.storeUseCase.getStore(any())).called(1);
    });
  });
}
