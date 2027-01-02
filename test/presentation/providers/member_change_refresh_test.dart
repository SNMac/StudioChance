import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/pending_member_controller.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';
import 'package:studio_chance/presentation/providers/store_membership_controller.dart';

import '../../helpers/fake_entities.dart';
import '../../helpers/mocks.dart';

/// 화면에 보이는 멤버·승인 대기 명단이 낡아 Rules가 거부했을 때 명단을 다시 읽는지
void main() {
  const storeId = 'store-123';

  late MockStoreUseCase storeUseCase;
  late ProviderContainer container;
  late ProviderSubscription<AsyncValue<Store?>> storeScreen;

  setUpAll(() => registerFallbackValue(UserRole.staff));

  setUp(() async {
    storeUseCase = MockStoreUseCase();
    container = ProviderContainer(
      overrides: [storeUseCaseProvider.overrideWith((ref) => storeUseCase)],
    );
    addTearDown(container.dispose);
    when(() => storeUseCase.getStore(any()))
        .thenAnswer((_) async => right(fakeStore));
    storeScreen = container.listen(storeDetailProvider(storeId), (_, _) {});
    await container.read(storeDetailProvider(storeId).future);
  });

  Future<void> approve(Exception error) async {
    when(
      () => storeUseCase.approveMember(
        storeId: any(named: 'storeId'),
        targetUid: any(named: 'targetUid'),
        role: any(named: 'role'),
      ),
    ).thenAnswer((_) async => left(error));
    await container
        .read(pendingMemberControllerProvider(storeId, 'left-1').notifier)
        .approve(role: UserRole.staff);
    await container.read(storeDetailProvider(storeId).future);
  }

  test('취소된 신청을 승인하다 거부되면 점포를 다시 읽는다', () async {
    await approve(StorePermissionDeniedException(message: '거부'));

    verify(() => storeUseCase.getStore(storeId)).called(2);
  });

  test('네트워크 오류로 실패하면 보던 점포를 그대로 둔다', () async {
    await approve(StoreNetworkException(message: '오프라인'));

    verify(() => storeUseCase.getStore(storeId)).called(1);
  });

  test('동시에 승인하면 명단을 다시 읽기를 서로 가로채도 모두 끝난다', () async {
    when(
      () => storeUseCase.approveMember(
        storeId: any(named: 'storeId'),
        targetUid: any(named: 'targetUid'),
        role: any(named: 'role'),
      ),
    ).thenAnswer((_) async => right(null));
    final firstRead = Completer<Either<Exception, Store>>();
    final secondRead = Completer<Either<Exception, Store>>();
    final reads = [firstRead, secondRead];
    when(() => storeUseCase.getStore(any()))
        .thenAnswer((_) => reads.removeAt(0).future);
    Future<bool> approve(String uid) => container
        .read(pendingMemberControllerProvider(storeId, uid).notifier)
        .approve(role: UserRole.staff);

    final first = approve('applicant-1');
    await pumpEventQueue();
    final second = approve('applicant-2');
    await pumpEventQueue();
    // 앞서 읽던 명단에는 두 번째 승인이 없을 수 있어 버려진다
    firstRead.complete(right(fakeStore));
    secondRead.complete(right(fakeStore));

    expect(await Future.wait([first, second]), [isTrue, isTrue]);
  });

  test('승인한 뒤 명단을 다시 읽지 못해도 자동 재시도를 기다리지 않고 성공으로 끝난다', () async {
    when(
      () => storeUseCase.approveMember(
        storeId: any(named: 'storeId'),
        targetUid: any(named: 'targetUid'),
        role: any(named: 'role'),
      ),
    ).thenAnswer((_) async => right(null));
    when(() => storeUseCase.getStore(any()))
        .thenAnswer((_) async => left(StoreNetworkException(message: '오프라인')));

    final result = container
        .read(pendingMemberControllerProvider(storeId, 'applicant-1').notifier)
        .approve(role: UserRole.staff);

    expect(await result.timeout(const Duration(seconds: 1)), isTrue);
  });

  test('명단을 다시 읽는 동안 화면이 모두 닫혀도 오류 없이 끝난다', () async {
    when(
      () => storeUseCase.removeMember(
        storeId: any(named: 'storeId'),
        targetUid: any(named: 'targetUid'),
      ),
    ).thenAnswer((_) async => right(null));
    final read = Completer<Either<Exception, Store>>();
    when(() => storeUseCase.getStore(any())).thenAnswer((_) => read.future);

    final result = container
        .read(pendingMemberControllerProvider(storeId, 'applicant-1').notifier)
        .reject();
    await pumpEventQueue();
    storeScreen.close();
    await container.pump();
    read.complete(right(fakeStore));

    expect(await result, isTrue);
  });

  test('이미 나간 멤버의 역할을 바꾸다 거부되면 점포를 다시 읽는다', () async {
    when(
      () => storeUseCase.updateMemberRole(
        storeId: any(named: 'storeId'),
        targetUid: any(named: 'targetUid'),
        newRole: any(named: 'newRole'),
      ),
    ).thenAnswer(
      (_) async => left(StorePermissionDeniedException(message: '거부')),
    );
    container.listen(storeMembershipControllerProvider, (_, _) {});

    await container
        .read(storeMembershipControllerProvider.notifier)
        .changeRole(storeId: storeId, uid: 'left-1', newRole: UserRole.viewer);
    await container.read(storeDetailProvider(storeId).future);

    verify(() => storeUseCase.getStore(storeId)).called(2);
  });
}
