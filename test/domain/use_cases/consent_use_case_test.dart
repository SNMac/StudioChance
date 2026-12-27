import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case.dart';

import '../../helpers/either_expectations.dart';
import '../../helpers/fake_analytics_repository.dart';
import '../../helpers/mocks.dart';

void main() {
  const uid = 'user-123';
  final offline = UserNetworkException(message: '오프라인');

  late MockUserRepository userRepository;

  /// 계정에 남긴 앱 설치 ID
  late List<String> savedInstanceIds;

  setUpAll(() => registerFallbackValue(ConsentType.usageData));

  setUp(() {
    userRepository = MockUserRepository();
    savedInstanceIds = [];
  });

  void stubSave(Either<Exception, void> result) => when(
    () => userRepository.saveConsent(
      uid: any(named: 'uid'),
      type: any(named: 'type'),
      isAgreed: any(named: 'isAgreed'),
    ),
  ).thenAnswer((_) async => result);

  void stubAddInstance(Either<Exception, void> result) =>
      when(
        () => userRepository.addAnalyticsInstance(
          uid: uid,
          instanceId: any(named: 'instanceId'),
        ),
      ).thenAnswer((invocation) async {
        savedInstanceIds.add(invocation.namedArguments[#instanceId] as String);
        return result;
      });

  ConsentUseCase useCaseWith(FakeAnalyticsRepository analytics) =>
      ConsentUseCaseImpl(
        userRepository: userRepository,
        analyticsRepository: analytics,
      );

  group('사용 데이터 수집 동의', () {
    for (final isAgreed in [true, false]) {
      test('${isAgreed ? '동의' : '철회'}를 저장하면 수집을 바로 바꾼다', () async {
        stubSave(right(null));
        stubAddInstance(right(null));
        final analytics = FakeAnalyticsRepository(isCollecting: !isAgreed);

        final result = await useCaseWith(analytics).saveConsent(
          uid: uid,
          type: ConsentType.usageData,
          isAgreed: isAgreed,
        );

        expectRight(result);
        expect(analytics.isCollecting, isAgreed);
      });

      test('${isAgreed ? '동의' : '철회'}를 저장하지 못하면 수집을 바꾸지 않는다', () async {
        stubSave(left(offline));
        final analytics = FakeAnalyticsRepository(isCollecting: !isAgreed);

        final result = await useCaseWith(analytics).saveConsent(
          uid: uid,
          type: ConsentType.usageData,
          isAgreed: isAgreed,
        );

        expect(expectLeft(result), offline);
        expect(analytics.isCollecting, !isAgreed);
      });
    }
  });

  test('스크린샷 전송 동의는 사용 데이터 수집을 바꾸지 않는다', () async {
    stubSave(right(null));
    final analytics = FakeAnalyticsRepository();

    await useCaseWith(analytics)
        .saveConsent(uid: uid, type: ConsentType.screenshot, isAgreed: true);

    expect(analytics.isCollecting, isFalse);
  });

  group('startUsageDataCollection', () {
    test('이 기기의 앱 설치 ID를 계정에 남기고 수집을 켠다', () async {
      stubAddInstance(right(null));
      final analytics = FakeAnalyticsRepository();

      expectRight(await useCaseWith(analytics).startUsageDataCollection(uid));

      expect(savedInstanceIds, [analytics.instanceId]);
      expect(analytics.isCollecting, isTrue);
    });

    // 끄면 앱 설치 ID가 바뀌므로, 끝나기 전의 ID를 남기면 모으는 ID와 달라진다
    test('끄는 도중에 켜면 다 끈 뒤의 앱 설치 ID를 남긴다', () async {
      stubAddInstance(right(null));
      final analytics = FakeAnalyticsRepository(isCollecting: true);
      final useCase = useCaseWith(analytics);

      final stopping = useCase.stopUsageDataCollection();
      final starting = useCase.startUsageDataCollection(uid);
      expectRight(await stopping);
      expectRight(await starting);

      expect(savedInstanceIds, [analytics.instanceId]);
      expect(analytics.isCollecting, isTrue);
    });

    // 남기지 못한 채 모으면 동의를 철회해도 그 데이터를 찾아 지울 수 없다
    test('앱 설치 ID를 남기지 못하면 수집을 켜지 않는다', () async {
      stubAddInstance(left(offline));
      final analytics = FakeAnalyticsRepository();

      final result = await useCaseWith(analytics).startUsageDataCollection(uid);

      expect(expectLeft(result), offline);
      expect(analytics.isCollecting, isFalse);
    });
  });
}
