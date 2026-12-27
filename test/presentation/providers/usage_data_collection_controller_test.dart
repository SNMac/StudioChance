import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/usage_data_collection_controller.dart';

import '../../helpers/fake_analytics_repository.dart';
import '../../helpers/fake_entities.dart';
import '../../helpers/mocks.dart';

void main() {
  const type = ConsentType.usageData;
  final agreedUser = fakeUser.copyWith(
    agreedNoticeVersions: {type: type.noticeVersion},
  );

  late ProviderContainer container;
  late FakeAnalyticsRepository analytics;
  late MockUserRepository userRepository;
  late Future<User?> Function() loadUser;

  /// 앱을 켠다. 기기에는 지난 실행의 수집 설정이 남아 있다
  Future<void> startApp({
    required Future<User?> Function() user,
    required bool wasCollecting,
  }) async {
    loadUser = user;
    analytics = FakeAnalyticsRepository(isCollecting: wasCollecting);
    userRepository = MockUserRepository();
    when(
      () => userRepository.addAnalyticsInstance(
        uid: any(named: 'uid'),
        instanceId: any(named: 'instanceId'),
      ),
    ).thenAnswer((_) async => right(null));
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith((ref) => loadUser()),
        consentUseCaseProvider.overrideWith(
          (ref) => ConsentUseCaseImpl(
            userRepository: userRepository,
            analyticsRepository: analytics,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    // MyApp이 watch하는 것처럼 계속 구독 중인 상태를 만든다
    container.listen(usageDataCollectionControllerProvider, (_, _) {});
    await pumpEventQueue();
  }

  Future<void> changeUser(Future<User?> Function() user) async {
    loadUser = user;
    container.invalidate(currentUserProvider);
    await pumpEventQueue();
  }

  test('동의한 계정으로 로그인하면 수집을 켠다', () async {
    await startApp(user: () async => null, wasCollecting: false);
    await changeUser(() async => agreedUser);
    expect(analytics.isCollecting, isTrue);
  });

  test('동의하지 않은 계정이면 기기에 켜져 있던 수집을 끈다', () async {
    await startApp(user: () async => fakeUser, wasCollecting: true);
    expect(analytics.isCollecting, isFalse);
  });

  test('로그아웃하면 수집을 끈다', () async {
    await startApp(user: () async => agreedUser, wasCollecting: true);
    expect(analytics.isCollecting, isTrue);

    await changeUser(() async => null);
    expect(analytics.isCollecting, isFalse);
  });

  // 켜기는 앱 설치 ID를 저장하는 응답을 기다린다. 그 사이 로그아웃하면 끄기가 먼저 끝난다
  test('수집을 켜는 도중 로그아웃하면 늦게 끝나도 켜지 않는다', () async {
    await startApp(user: () async => null, wasCollecting: false);
    final saving = Completer<Either<Exception, void>>();
    when(
      () => userRepository.addAnalyticsInstance(
        uid: any(named: 'uid'),
        instanceId: any(named: 'instanceId'),
      ),
    ).thenAnswer((_) => saving.future);
    await changeUser(() async => agreedUser);

    await changeUser(() async => null);
    saving.complete(right(null));
    await pumpEventQueue();

    expect(analytics.isCollecting, isFalse);
  });

  // 가입 중에는 동의를 저장해도 사용자 정보를 다시 읽지 않아, 여기서는 동의하지 않은 사용자로 보인다
  test('가입 중에 동의하고 닉네임을 정하기 전에 로그아웃해도 수집을 끈다', () async {
    final newUser = fakeUser.copyWith(nickname: null);
    await startApp(user: () async => newUser, wasCollecting: false);
    when(
      () => userRepository.saveConsent(
        uid: newUser.id,
        type: type,
        isAgreed: true,
      ),
    ).thenAnswer((_) async => right(null));
    await container
        .read(consentUseCaseProvider)
        .saveConsent(uid: newUser.id, type: type, isAgreed: true);
    expect(analytics.isCollecting, isTrue);

    await changeUser(() async => null);
    expect(analytics.isCollecting, isFalse);
  });

  test('사용자 정보를 읽지 못하면 지난 실행의 설정을 그대로 둔다', () async {
    await startApp(
      user: () async => throw UserNetworkException(message: '오프라인'),
      wasCollecting: true,
    );
    expect(analytics.isCollecting, isTrue);
  });
}
