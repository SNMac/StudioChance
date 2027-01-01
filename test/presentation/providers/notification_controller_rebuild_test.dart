import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/constants/notification_constants.dart';
import 'package:studio_chance/domain/entities/push_message.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/use_cases/notification_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/notification_controller.dart';
import 'package:studio_chance/router/app_router.dart';
import 'package:studio_chance/router/router_path.dart';

import '../../helpers/fake_entities.dart';
import '../../helpers/fake_notification_use_case.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeNotificationUseCase useCase;
  late ProviderContainer container;
  late GoRouter router;
  User? currentUser;

  final storeLocation = storeDetailLocation('store-1');

  setUp(() {
    currentUser = null;
    router = GoRouter(
      routes: [
        for (final path in ['/', storeLocation])
          GoRoute(path: path, builder: (_, _) => const SizedBox()),
      ],
    );
    useCase = FakeNotificationUseCase();
    container = ProviderContainer(
      overrides: [
        currentUserProvider.overrideWith((ref) => currentUser),
        notificationUseCaseProvider.overrideWith((ref) => useCase),
        goRouterProvider.overrideWith((ref) => router),
      ],
    );
    // MyApp이 watch하는 것처럼 계속 구독 중인 상태를 만든다.
    container.listen(notificationControllerProvider, (_, _) {});
  });

  tearDown(() async {
    container.dispose();
    router.dispose();
    await useCase.dispose();
  });

  /// [user]로 사용자 정보가 갱신된 상황(닉네임 변경, 점포 생성·수정 등)을 만든다.
  Future<void> refreshCurrentUser(User? user) async {
    currentUser = user;
    container.invalidate(currentUserProvider);
    await pumpEventQueue();
    await container.read(notificationControllerProvider.future);
  }

  test('같은 계정의 사용자 정보가 갱신돼도 알림 초기화를 다시 하지 않는다', () async {
    currentUser = fakeUser.copyWith(id: 'uidA');
    await container.read(notificationControllerProvider.future);

    await refreshCurrentUser(fakeUser.copyWith(id: 'uidA', nickname: '새 닉네임'));

    expect(useCase.savedInstallations, [
      ('uidA', FakeNotificationUseCase.deviceFid),
    ], reason: '같은 계정이면 기기를 다시 등록할 이유가 없다');
    expect(useCase.requestPermissionCallCount, 1);

    // 구독을 해제했다가 다시 걸지 않았으므로 FID가 바뀌어도 계속 처리돼야 한다.
    useCase.savedInstallations.clear();
    useCase.emitRegistered('new-fid');
    await pumpEventQueue();

    expect(useCase.savedInstallations, [('uidA', 'new-fid')]);
  });

  test('로그아웃 후 다른 계정으로 로그인하면 새 계정의 기기로 등록한다', () async {
    currentUser = fakeUser.copyWith(id: 'uidA');
    await container.read(notificationControllerProvider.future);

    await refreshCurrentUser(null);

    // 로그아웃한 동안 SDK가 스스로 등록해도 예전 계정의 기기로 되살리지 않는다.
    useCase.emitRegistered(FakeNotificationUseCase.deviceFid);
    await pumpEventQueue();
    expect(useCase.savedInstallations, [
      ('uidA', FakeNotificationUseCase.deviceFid),
    ]);

    await refreshCurrentUser(fakeUser.copyWith(id: 'uidB'));

    expect(useCase.savedInstallations, [
      ('uidA', FakeNotificationUseCase.deviceFid),
      ('uidB', FakeNotificationUseCase.deviceFid),
    ]);

    // 다시 등록된 FID는 새 계정으로만 저장돼야 한다.
    useCase.savedInstallations.clear();
    useCase.emitRegistered('new-fid');
    await pumpEventQueue();

    expect(useCase.savedInstallations, [('uidB', 'new-fid')]);
  });

  group('다시 동의받는 동안 누른 알림은', () {
    const message = PushMessage(
      type: joinApprovedNotificationType,
      data: {'storeId': 'store-1'},
    );

    String location() => router.routeInformationProvider.value.uri.path;

    setUp(() async {
      await refreshCurrentUser(
        fakeUser.copyWith(id: 'uidA', agreedNoticeVersions: {}),
      );

      useCase.emitOpenedAppMessage(message);
      await pumpEventQueue();
      expect(location(), '/');
    });

    test('동의를 마치면 연다', () async {
      await refreshCurrentUser(fakeUser.copyWith(id: 'uidA'));

      expect(location(), storeLocation);
    });

    test('로그아웃하면 버리고, 다음에 로그인한 계정에서 열지 않는다', () async {
      await refreshCurrentUser(null);
      await refreshCurrentUser(fakeUser.copyWith(id: 'uidB'));

      expect(location(), '/');
    });
  });
}
