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
  late MockUserRepository userRepository;

  setUpAll(() => registerFallbackValue(ConsentType.usageData));

  setUp(() => userRepository = MockUserRepository());

  void stubSave(Either<Exception, void> result) => when(
    () => userRepository.saveConsent(
      uid: any(named: 'uid'),
      type: any(named: 'type'),
      isAgreed: any(named: 'isAgreed'),
    ),
  ).thenAnswer((_) async => result);

  ConsentUseCase useCaseWith(FakeAnalyticsRepository analytics) =>
      ConsentUseCaseImpl(
        userRepository: userRepository,
        analyticsRepository: analytics,
      );

  group('사용 데이터 수집 동의', () {
    for (final isAgreed in [true, false]) {
      test('${isAgreed ? '동의' : '철회'}를 저장하면 수집을 바로 바꾼다', () async {
        stubSave(right(null));
        final analytics = FakeAnalyticsRepository(isCollecting: !isAgreed);

        final result = await useCaseWith(analytics).saveConsent(
          uid: 'user-123',
          type: ConsentType.usageData,
          isAgreed: isAgreed,
        );

        expectRight(result);
        expect(analytics.isCollecting, isAgreed);
      });

      test('${isAgreed ? '동의' : '철회'}를 저장하지 못하면 수집을 바꾸지 않는다', () async {
        final error = UserNetworkException(message: '오프라인');
        stubSave(left(error));
        final analytics = FakeAnalyticsRepository(isCollecting: !isAgreed);

        final result = await useCaseWith(analytics).saveConsent(
          uid: 'user-123',
          type: ConsentType.usageData,
          isAgreed: isAgreed,
        );

        expect(expectLeft(result), error);
        expect(analytics.isCollecting, !isAgreed);
      });
    }
  });

  test('스크린샷 전송 동의는 사용 데이터 수집을 바꾸지 않는다', () async {
    stubSave(right(null));
    final analytics = FakeAnalyticsRepository();

    await useCaseWith(analytics).saveConsent(
      uid: 'user-123',
      type: ConsentType.screenshot,
      isAgreed: true,
    );

    expect(analytics.isCollecting, isFalse);
  });
}
