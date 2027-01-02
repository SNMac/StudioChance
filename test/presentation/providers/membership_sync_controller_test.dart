import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/common/utils/crash_context.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';
import 'package:studio_chance/domain/use_cases/auth_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/user_use_case.dart';
import 'package:studio_chance/domain/use_cases/user_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/account_deletion_controller.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/membership_sync_controller.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';

import '../../helpers/fake_crash_context.dart';
import '../../helpers/fake_entities.dart';
import '../../helpers/mocks.dart';

UserStoreInfo _storeInfo(String id, {UserRole role = UserRole.staff}) =>
    UserStoreInfo(
      id: id,
      name: '점포 $id',
      role: role,
      color: StoreColor.red,
      memo: '',
    );

void main() {
  final storeA = _storeInfo('a');
  final storeB = _storeInfo('b');
  final user = fakeUser.copyWith(storeInfos: [storeA, storeB]);

  late ProviderContainer container;
  late MockAuthUseCase authUseCase;

  /// 서버에서 오는 내 점포 항목
  late StreamController<List<UserStoreInfo>> storeInfos;
  late int subscriptionCount;
  late int userLoadCount;
  late Map<String, int> storeLoadCounts;

  Future<void> startApp(
    User? user, {
    Future<void> Function() settle = pumpEventQueue,
  }) async {
    subscriptionCount = 0;
    userLoadCount = 0;
    storeLoadCounts = {};
    storeInfos = StreamController();
    authUseCase = MockAuthUseCase();
    final userRepository = MockUserRepository();
    when(() => userRepository.watchStoreInfos(fakeUser.id)).thenAnswer((_) {
      subscriptionCount++;
      return storeInfos.stream;
    });
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        crashContextProvider.overrideWithValue(FakeCrashContext()),
        authUseCaseProvider.overrideWithValue(authUseCase),
        userUseCaseProvider.overrideWithValue(UserUseCaseImpl(userRepository)),
        currentUserProvider.overrideWith((ref) async {
          userLoadCount++;
          return user;
        }),
        storeDetailProvider.overrideWith((ref, storeId) async {
          storeLoadCounts.update(storeId, (n) => n + 1, ifAbsent: () => 1);
          return fakeStore;
        }),
      ],
    );
    addTearDown(container.dispose);
    // MyApp이 watch하는 것처럼 계속 구독 중인 상태를 만든다
    container.listen(membershipSyncControllerProvider, (_, _) {});
    // 점포 상세를 보고 있다
    for (final storeId in ['a', 'b', 'c']) {
      container.listen(storeDetailProvider(storeId), (_, _) {});
    }
    await settle();
  }

  Future<void> receive(List<UserStoreInfo> infos) async {
    storeInfos.add(infos);
    await pumpEventQueue();
  }

  test('구독하고 처음 온 점포가 이미 읽은 것과 같으면 다시 읽지 않는다', () async {
    await startApp(user);

    await receive([storeA, storeB]);

    expect(userLoadCount, 1);
    expect(storeLoadCounts, {'a': 1, 'b': 1, 'c': 1});
  });

  // 스태프와 뷰어 사이의 역할 변경에는 알림이 없다
  test('관리자가 내 역할을 바꾸면 사용자 정보와 그 점포 상세만 다시 읽는다', () async {
    await startApp(user);
    await receive([storeA, storeB]);

    await receive([storeA, storeB.copyWith(role: UserRole.viewer)]);

    expect(userLoadCount, 2);
    expect(storeLoadCounts, {'a': 1, 'b': 2, 'c': 1});
  });

  test('추방되어 사라진 점포와 새로 생긴 점포도 다시 읽는다', () async {
    await startApp(user);
    await receive([storeA, storeB]);

    await receive([storeA, _storeInfo('c')]);

    expect(userLoadCount, 2);
    expect(storeLoadCounts, {'a': 1, 'b': 2, 'c': 2});
  });

  // 연결이 끊겼다 돌아오면 바뀐 것이 없어도 온다
  test('같은 점포가 다시 오면 다시 읽지 않는다', () async {
    await startApp(user);
    final changed = [storeA, storeB.copyWith(role: UserRole.viewer)];
    await receive(changed);
    expect(userLoadCount, 2);

    await receive([...changed.reversed]);

    expect(userLoadCount, 2);
  });

  // 오프라인으로 켜면 기기에 남은 사용자 정보를 읽는다. 연결된 뒤 처음 온 것이 그동안의 변경이다
  test('처음 온 점포가 이미 읽은 것과 다르면 다시 읽는다', () async {
    await startApp(user);

    await receive([storeA]);

    expect(userLoadCount, 2);
    expect(storeLoadCounts, {'a': 1, 'b': 2, 'c': 1});
  });

  // 삭제 중인 계정을 다시 읽으면 안 된다 (ADR-0005)
  test('이 기기에서 계정을 삭제하는 중에는 점포가 정리되어도 다시 읽지 않는다', () async {
    await startApp(user);
    await receive([storeA, storeB]);
    final deletion = Completer<Either<Exception, void>>();
    when(() => authUseCase.delete()).thenAnswer((_) => deletion.future);
    final deleting = container
        .read(accountDeletionControllerProvider.notifier)
        .delete();

    await receive([storeA]);
    await receive([]);

    expect(userLoadCount, 1);
    expect(storeLoadCounts, {'a': 1, 'b': 1, 'c': 1});
    deletion.complete(right(null));
    await deleting;
  });

  // 네트워크 오류로 멈추면 일부 점포만 정리되어 있을 수 있다
  test('계정 삭제가 중간에 실패하면 다음에 온 점포로 정리된 점포까지 반영한다', () async {
    await startApp(user);
    await receive([storeA, storeB]);
    final deletion = Completer<Either<Exception, void>>();
    when(() => authUseCase.delete()).thenAnswer((_) => deletion.future);
    final deleting = container
        .read(accountDeletionControllerProvider.notifier)
        .delete();
    await receive([storeA]);
    deletion.complete(left(Exception('네트워크 오류')));
    await deleting;

    await receive([storeA]);

    expect(userLoadCount, 2);
    expect(storeLoadCounts, {'a': 1, 'b': 2, 'c': 1});
  });

  // 오류가 나면 Firestore는 더 보내지 않는다
  testWidgets('지켜보다가 끊기면 잠시 뒤 다시 지켜본다', (tester) async {
    await startApp(
      user,
      settle: () => tester.pump(const Duration(milliseconds: 1)),
    );
    expect(subscriptionCount, 1);
    final broken = storeInfos;
    storeInfos = StreamController();

    broken.addError(Exception('일시적인 오류'));
    await tester.pump();
    expect(subscriptionCount, 1);
    await tester.pump(const Duration(minutes: 1));
    await tester.pump(const Duration(milliseconds: 1));

    expect(subscriptionCount, 2);
    expect(storeInfos.hasListener, isTrue);
  });

  // 안내 창을 확인하기 전에 다시 읽으면 가입 화면을 건너뛰고 홈으로 넘어간다
  test('가입을 마치기 전에는 지켜보지 않는다', () async {
    await startApp(user.copyWith(nickname: null));

    expect(subscriptionCount, 0);
  });

  test('로그아웃한 상태에서는 지켜보지 않는다', () async {
    await startApp(null);

    expect(subscriptionCount, 0);
  });
}
