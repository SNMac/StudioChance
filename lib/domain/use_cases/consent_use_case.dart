import 'package:fpdart/fpdart.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/domain/repository_interfaces/analytics_repository.dart';
import 'package:studio_chance/domain/repository_interfaces/user_repository.dart';

abstract interface class ConsentUseCase {
  /// 동의를 저장하거나([isAgreed]가 true) 철회한다. 오프라인이면 실패한다 (ADR-0010)
  /// - 사용 데이터 수집 동의는 저장한 뒤 이 기기의 수집에 바로 적용한다
  Future<Either<Exception, void>> saveConsent({
    required String uid,
    required ConsentType type,
    required bool isAgreed,
  });

  /// 이 기기의 사용 데이터 수집을 켜거나 끈다
  Future<Either<Exception, void>> setUsageDataCollection({
    required bool isEnabled,
  });
}

class ConsentUseCaseImpl implements ConsentUseCase {
  final UserRepository _userRepository;
  final AnalyticsRepository _analyticsRepository;

  const ConsentUseCaseImpl({
    required this._userRepository,
    required this._analyticsRepository,
  });

  @override
  Future<Either<Exception, void>> saveConsent({
    required String uid,
    required ConsentType type,
    required bool isAgreed,
  }) {
    return TaskEither(
      () =>
          _userRepository.saveConsent(uid: uid, type: type, isAgreed: isAgreed),
    ).flatMap((_) {
      if (type != ConsentType.usageData) return TaskEither.right(null);

      // 동의는 이미 저장했으므로 수집을 바꾸지 못해도 실패로 알리지 않는다.
      // 다음에 사용자 정보를 읽을 때 저장된 동의에 맞춰 다시 적용한다
      return TaskEither(() => setUsageDataCollection(isEnabled: isAgreed))
          .orElse((_) => TaskEither.right(null));
    }).run();
  }

  @override
  Future<Either<Exception, void>> setUsageDataCollection({
    required bool isEnabled,
  }) => _analyticsRepository.setCollectionEnabled(isEnabled);
}
