import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/domain/use_cases/auth_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/server_clock_use_case.dart';
import 'package:studio_chance/domain/use_cases/server_clock_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/auth_provider.dart';
import 'package:studio_chance/presentation/providers/server_clock_offset_provider.dart';
import 'package:studio_chance/presentation/providers/store_membership_controller.dart';

import '../../helpers/fake_entities.dart';
import '../../helpers/mocks.dart';

void main() {
  /// 점포 복구가 [error]로 실패한 뒤 사용자 정보를 모두 몇 번 읽었는지
  Future<int> userReadsAfterRestoreFails(Exception error) async {
    final storeUseCase = MockStoreUseCase();
    when(() => storeUseCase.restoreStore(any()))
        .thenAnswer((_) async => left(error));
    var readCount = 0;
    final container = ProviderContainer(
      overrides: [
        storeUseCaseProvider.overrideWith((ref) => storeUseCase),
        currentUserProvider.overrideWith((ref) async {
          readCount++;
          return fakeUser;
        }),
      ],
    );
    addTearDown(container.dispose);
    container.listen(currentUserProvider, (_, _) {});
    container.listen(storeMembershipControllerProvider, (_, _) {});
    await container.read(currentUserProvider.future);

    await container
        .read(storeMembershipControllerProvider.notifier)
        .restoreStore('store-123');
    await container.read(currentUserProvider.future);
    return readCount;
  }

  test('복구 기한이 지났으면 사용자 정보를 다시 읽는다', () async {
    final readCount = await userReadsAfterRestoreFails(
      StoreRestoreDeadlinePassedException(message: '기한 지남'),
    );

    expect(readCount, 2);
  });

  test('네트워크 오류로 복구하지 못하면 사용자 정보를 다시 읽지 않는다', () async {
    final readCount = await userReadsAfterRestoreFails(
      StoreNetworkException(message: '오프라인'),
    );

    expect(readCount, 1);
  });

  test('서버 시각을 받지 못해 남아 있던 기한 지난 점포가 복구를 거부당하면 목록에서 빠진다', () async {
    // 기기 시계로는 기한까지 1시간이 남았지만 서버 시각으로는 1시간이 지났다
    final storeInfo = fakeUser.storeInfos.single.copyWith(
      deletedAt: DateTime.now()
          .subtract(const Duration(days: storeSoftDeleteDays))
          .add(const Duration(hours: 1)),
    );
    final authUseCase = MockAuthUseCase();
    when(() => authUseCase.fetchOrCreateUser(fakeAuthInfo)).thenAnswer(
      (_) async => right(fakeUser.copyWith(storeInfos: [storeInfo])),
    );
    final serverClockRepository = MockServerClockRepository();
    final offsets = <Either<Exception, Duration>>[
      left(Exception('서버 시각 조회 실패')),
      right(const Duration(hours: 2)),
    ];
    when(() => serverClockRepository.getServerClockOffset())
        .thenAnswer((_) async => offsets.removeAt(0));
    final storeUseCase = MockStoreUseCase();
    when(() => storeUseCase.restoreStore(any())).thenAnswer(
      (_) async => left(StoreRestoreDeadlinePassedException(message: '기한 지남')),
    );
    final container = ProviderContainer(
      overrides: [
        authStateChangesProvider.overrideWith(
          (ref) => Stream.value(fakeAuthInfo),
        ),
        authUseCaseProvider.overrideWith((ref) => authUseCase),
        serverClockUseCaseProvider.overrideWith(
          (ref) => ServerClockUseCaseImpl(serverClockRepository),
        ),
        storeUseCaseProvider.overrideWith((ref) => storeUseCase),
      ],
    );
    addTearDown(container.dispose);
    container.listen(currentUserProvider, (_, _) {});
    // 점포 상세 화면이 남은 기간을 보여주려고 보고 있다
    container.listen(serverClockOffsetProvider, (_, _) {});
    container.listen(storeMembershipControllerProvider, (_, _) {});
    final before = await container.read(currentUserProvider.future);
    expect(before?.storeInfos, [storeInfo]);

    await container
        .read(storeMembershipControllerProvider.notifier)
        .restoreStore(storeInfo.id);

    final after = await container.read(currentUserProvider.future);
    expect(after?.storeInfos, isEmpty);
    verify(() => authUseCase.fetchOrCreateUser(fakeAuthInfo)).called(2);
  });
}
