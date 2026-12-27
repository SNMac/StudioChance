import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/domain/entities/account_consent.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/consent_sync_controller.dart';

import '../../helpers/fake_analytics_repository.dart';
import '../../helpers/fake_entities.dart';
import '../../helpers/mocks.dart';

void main() {
  const type = ConsentType.usageData;
  final agreed = {type: type.noticeVersion};

  late ProviderContainer container;
  late FakeAnalyticsRepository analytics;

  /// 서버에서 오는 계정의 동의. null은 계정 문서가 사라진 것이다
  late StreamController<AccountConsent?> account;
  late int subscriptionCount;
  late int userLoadCount;

  /// 계정에 다시 남긴 앱 설치 ID
  late List<String> restoredInstanceIds;

  Future<void> startApp(
    User? user, {
    Future<void> Function() settle = pumpEventQueue,
  }) async {
    userLoadCount = 0;
    subscriptionCount = 0;
    restoredInstanceIds = [];
    account = StreamController();
    analytics = FakeAnalyticsRepository(isCollecting: true);
    final userRepository = MockUserRepository();
    when(() => userRepository.watchAccountConsent(fakeUser.id)).thenAnswer((_) {
      subscriptionCount++;
      return account.stream;
    });
    when(
      () => userRepository.addAnalyticsInstance(
        uid: fakeUser.id,
        instanceId: any(named: 'instanceId'),
      ),
    ).thenAnswer((invocation) async {
      restoredInstanceIds.add(invocation.namedArguments[#instanceId] as String);
      return right(null);
    });
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith((ref) async {
          userLoadCount++;
          return user;
        }),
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
    container.listen(consentSyncControllerProvider, (_, _) {});
    await settle();
  }

  Future<void> receive(
    Map<ConsentType, int> versions, {
    List<String> instanceIds = const [],
  }) async {
    account.add(
      AccountConsent(
        agreedNoticeVersions: versions,
        analyticsInstanceIds: instanceIds,
      ),
    );
    await pumpEventQueue();
  }

  test('다른 기기에서 동의를 철회하면 사용자 정보를 다시 읽는다', () async {
    await startApp(fakeUser.copyWith(agreedNoticeVersions: agreed));
    expect(userLoadCount, 1);

    await receive({});

    expect(userLoadCount, 2);
  });

  test('로그인 기록처럼 동의가 그대로인 변경에는 다시 읽지 않는다', () async {
    await startApp(fakeUser.copyWith(agreedNoticeVersions: agreed));

    await receive({...agreed});

    expect(userLoadCount, 1);
  });

  // 다시 읽으면 삭제 중인 계정을 새 사용자로 보고 문서를 다시 만든다 (ADR-0005)
  test('계정이 삭제되면 사용자 정보를 다시 읽지 않고 수집만 끈다', () async {
    await startApp(fakeUser.copyWith(agreedNoticeVersions: agreed));

    account.add(null);
    await pumpEventQueue();

    expect(userLoadCount, 1);
    expect(analytics.isCollecting, isFalse);
  });

  // 그동안 연결이 끊겨 있던 이 기기는 계속 모으고 있는데 ID는 철회할 때 지워졌다. 다시 남기지 않으면
  // 다음에 철회해도 이 기기의 데이터가 지워지지 않는다
  test('다른 기기에서 철회했다가 다시 동의해 이 기기의 ID가 없으면 다시 남긴다', () async {
    await startApp(fakeUser.copyWith(agreedNoticeVersions: agreed));
    await receive(agreed, instanceIds: [analytics.instanceId]);
    expect(restoredInstanceIds, isEmpty);

    await receive(agreed, instanceIds: ['other-device']);

    expect(restoredInstanceIds, [analytics.instanceId]);
    expect(analytics.isCollecting, isTrue);
  });

  test('사용 데이터 수집에 동의하지 않았으면 ID를 남기지 않는다', () async {
    await startApp(fakeUser);

    await receive({});

    expect(restoredInstanceIds, isEmpty);
  });

  // 오류가 나면 Firestore는 더 보내지 않는다. 그대로 두면 앱을 다시 켤 때까지 철회를 모른다
  testWidgets('지켜보다가 끊기면 잠시 뒤 다시 지켜본다', (tester) async {
    await startApp(
      fakeUser.copyWith(agreedNoticeVersions: agreed),
      settle: () => tester.pump(const Duration(milliseconds: 1)),
    );
    expect(subscriptionCount, 1);
    final broken = account;
    account = StreamController();

    broken.addError(Exception('일시적인 오류'));
    await tester.pump();
    expect(subscriptionCount, 1);
    await tester.pump(const Duration(minutes: 1));
    await tester.pump(const Duration(milliseconds: 1));

    expect(subscriptionCount, 2);
    expect(account.hasListener, isTrue);
  });

  // 가입 중에 다시 읽으면 가입이 끝난 것으로 보고 홈으로 넘어갈 수 있다
  test('가입을 마치기 전에는 지켜보지 않는다', () async {
    await startApp(fakeUser.copyWith(nickname: null));

    expect(account.hasListener, isFalse);
  });

  test('로그아웃한 상태에서는 지켜보지 않는다', () async {
    await startApp(null);

    expect(account.hasListener, isFalse);
  });
}
