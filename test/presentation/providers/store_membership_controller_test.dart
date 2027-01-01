import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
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
}
