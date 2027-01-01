import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/home_store_filter_controller.dart';
import 'package:studio_chance/presentation/providers/hour_height_preference_provider.dart';

import '../../helpers/fake_entities.dart';

void main() {
  Exception? userError;

  setUp(() {
    userError = null;
    SharedPreferences.setMockInitialValues({});
  });

  ProviderContainer buildContainer({
    required List<String> storeIds,
    String uid = 'user-123',
  }) {
    final container = ProviderContainer(
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async => userError == null
              ? fakeUserWithStores(storeIds).copyWith(id: uid)
              : throw userError!,
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('선택되지 않은 점포를 선택에 추가한다', () async {
    final container = buildContainer(storeIds: ['s1', 's2']);
    await container.read(currentUserProvider.future);

    final notifier = container.read(homeStoreFilterControllerProvider.notifier);
    notifier.toggle('s1'); // s1 해제
    expect(container.read(homeStoreFilterControllerProvider), {'s2'});

    notifier.ensureSelected('s1');

    expect(container.read(homeStoreFilterControllerProvider), {'s1', 's2'});
  });

  test('이미 선택된 점포면 상태가 그대로다', () async {
    final container = buildContainer(storeIds: ['s1', 's2']);
    await container.read(currentUserProvider.future);

    final before = container.read(homeStoreFilterControllerProvider);
    container
        .read(homeStoreFilterControllerProvider.notifier)
        .ensureSelected('s1');

    expect(container.read(homeStoreFilterControllerProvider), before);
  });

  test('사용자 정보를 다시 불러오는 동안에도 선택 상태를 유지한다', () async {
    final container = buildContainer(storeIds: ['s1', 's2']);
    final sub = container.listen(homeStoreFilterControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(currentUserProvider.future);
    expect(container.read(homeStoreFilterControllerProvider), {'s1', 's2'});

    // 점포 수정 저장 등으로 currentUser를 갱신하면 새 값이 올 때까지 로딩 상태가 된다
    container.invalidate(currentUserProvider);

    // 로딩 중 빈 선택이 되면 홈 캘린더가 빈 예약 목록을 내보낸다
    expect(container.read(homeStoreFilterControllerProvider), {'s1', 's2'});
  });

  // 선택이 비면 홈 캘린더에서 예약이 모두 사라진다
  test('사용자 정보를 다시 읽지 못해도 선택 상태를 유지한다', () async {
    final container = buildContainer(storeIds: ['s1', 's2']);
    final selected = container.listen(
      homeStoreFilterControllerProvider,
      (_, _) {},
    );
    final isFiltered = container.listen(isHomeStoreFilteredProvider, (_, _) {});
    addTearDown(selected.close);
    addTearDown(isFiltered.close);
    await container.read(currentUserProvider.future);
    await container.read(sharedPreferencesProvider.future);
    container.read(homeStoreFilterControllerProvider.notifier).toggle('s1');

    userError = UserNetworkException(message: '오프라인');
    container.invalidate(currentUserProvider);
    await pumpEventQueue();

    expect(container.read(currentUserProvider).hasError, isTrue);
    expect(selected.read(), {'s2'});
    expect(isFiltered.read(), isTrue);
  });

  group('계정별 저장', () {
    /// [uid]로 로그인해 저장된 선택까지 불러온다
    Future<ProviderContainer> signIn(String uid) async {
      final container = buildContainer(storeIds: ['s1', 's2'], uid: uid);
      container.listen(homeStoreFilterControllerProvider, (_, _) {});
      await container.read(currentUserProvider.future);
      await container.read(sharedPreferencesProvider.future);
      return container;
    }

    Future<void> toggle(ProviderContainer container, String storeId) async {
      container
          .read(homeStoreFilterControllerProvider.notifier)
          .toggle(storeId);
      await pumpEventQueue();
    }

    test('다른 계정이 저장한 값은 적용되지 않는다', () async {
      await toggle(await signIn('user-a'), 's1');

      final other = await signIn('user-b');

      expect(other.read(homeStoreFilterControllerProvider), {'s1', 's2'});
    });

    test('저장해도 다른 계정의 값을 바꾸지 않는다', () async {
      await toggle(await signIn('user-a'), 's1');

      await toggle(await signIn('user-b'), 's2');

      final again = await signIn('user-a');
      expect(again.read(homeStoreFilterControllerProvider), {'s2'});
    });
  });

  test('뺀 점포가 있을 때만 필터 중이고 사용자 정보가 없으면 아니다', () async {
    final container = buildContainer(storeIds: ['s1', 's2']);
    final sub = container.listen(isHomeStoreFilteredProvider, (_, _) {});
    addTearDown(sub.close);
    expect(sub.read(), isFalse);

    await container.read(currentUserProvider.future);
    await container.read(sharedPreferencesProvider.future);
    expect(sub.read(), isFalse);

    container.read(homeStoreFilterControllerProvider.notifier).toggle('s1');
    expect(sub.read(), isTrue);

    container.read(homeStoreFilterControllerProvider.notifier).toggle('s1');
    expect(sub.read(), isFalse);
  });
}
