import 'package:fpdart/fpdart.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/domain/entities/account_consent.dart';
import 'package:studio_chance/domain/repository_interfaces/analytics_repository.dart';
import 'package:studio_chance/domain/repository_interfaces/user_repository.dart';

abstract interface class ConsentUseCase {
  /// 값이 true인 동의는 저장하고 false인 동의는 철회한다. 오프라인이면 실패한다 (ADR-0010)
  /// - 사용 데이터 수집 동의는 저장한 뒤 이 기기의 수집에 바로 적용한다
  Future<Either<Exception, void>> saveConsents({
    required String uid,
    required Map<ConsentType, bool> agreements,
  });

  /// 이 기기의 사용 데이터 수집을 켠다. 동의한 계정([uid])에만 쓴다
  ///
  /// 앱 설치 ID를 계정에 먼저 남긴다. 남기지 못하면 나중에 데이터를 찾아 지울 수 없으므로
  /// 켜지 않고 실패한다. 이미 켜져 있었다면 그때 남긴 ID가 있으므로 그대로 둔다
  Future<Either<Exception, void>> startUsageDataCollection(String uid);

  /// 이 기기의 사용 데이터 수집을 끄고 기기에 남은 기록을 지운다
  Future<Either<Exception, void>> stopUsageDataCollection();

  /// 이 기기의 앱 설치 ID가 계정([savedInstanceIds])에서 사라졌으면 다시 남긴다
  ///
  /// 이 기기의 연결이 끊긴 동안 다른 기기에서 철회했다가 다시 동의하면, 이 기기는 계속 모으는데
  /// ID는 지워져 있어 다음에 철회해도 데이터를 지울 수 없다
  Future<Either<Exception, void>> restoreAnalyticsInstance(
    String uid, {
    required List<String> savedInstanceIds,
  });

  /// 계정에 저장된 동의를 지켜본다. 다른 기기에서 바꾼 것도 오고, 계정이 삭제되면 null이 온다
  Stream<AccountConsent?> watchAccountConsent(String uid);
}

class ConsentUseCaseImpl implements ConsentUseCase {
  final UserRepository _userRepository;
  final AnalyticsRepository _analyticsRepository;

  /// 수집을 켜고 끈 요청의 번호. 켜기는 앱 설치 ID를 저장하는 응답을 기다리므로, 그 사이 로그아웃이나
  /// 철회로 끈 것을 늦게 끝난 켜기가 되돌리지 않도록 마지막 요청만 적용한다
  int _lastCollectionRequest = 0;
  Future<void> _lastStop = Future.value();

  ConsentUseCaseImpl({
    required this._userRepository,
    required this._analyticsRepository,
  });

  @override
  Future<Either<Exception, void>> saveConsents({
    required String uid,
    required Map<ConsentType, bool> agreements,
  }) {
    return TaskEither(
      () => _userRepository.saveConsents(uid: uid, agreements: agreements),
    ).flatMap((_) {
      final isUsageDataAgreed = agreements[ConsentType.usageData];
      if (isUsageDataAgreed == null) return TaskEither.right(null);

      // 동의는 이미 저장했으므로 수집을 바꾸지 못해도 실패로 알리지 않는다.
      // 다음에 사용자 정보를 읽을 때 저장된 동의에 맞춰 다시 적용한다
      return TaskEither(
        () => isUsageDataAgreed
            ? startUsageDataCollection(uid)
            : stopUsageDataCollection(),
      ).orElse((_) => TaskEither.right(null));
    }).run();
  }

  @override
  Future<Either<Exception, void>> startUsageDataCollection(String uid) async {
    final request = ++_lastCollectionRequest;
    // 끄면 앱 설치 ID가 바뀌므로 다 끈 뒤의 ID를 남긴다
    await _lastStop;

    return TaskEither(() => _analyticsRepository.getInstanceId())
        .flatMap(
          (instanceId) => TaskEither(
            () => _userRepository.addAnalyticsInstance(
              uid: uid,
              instanceId: instanceId,
            ),
          ),
        )
        .flatMap(
          (_) => request == _lastCollectionRequest
              ? TaskEither(
                  () => _analyticsRepository.setCollectionEnabled(true),
                )
              : TaskEither<Exception, void>.right(null),
        )
        .run();
  }

  @override
  Future<Either<Exception, void>> stopUsageDataCollection() {
    _lastCollectionRequest++;
    final stopping = _analyticsRepository.setCollectionEnabled(false);
    _lastStop = stopping;
    return stopping;
  }

  @override
  Future<Either<Exception, void>> restoreAnalyticsInstance(
    String uid, {
    required List<String> savedInstanceIds,
  }) => TaskEither(() => _analyticsRepository.getInstanceId())
      .flatMap(
        (instanceId) => savedInstanceIds.contains(instanceId)
            ? TaskEither<Exception, void>.right(null)
            : TaskEither(
                () => _userRepository.addAnalyticsInstance(
                  uid: uid,
                  instanceId: instanceId,
                ),
              ),
      )
      .run();

  @override
  Stream<AccountConsent?> watchAccountConsent(String uid) =>
      _userRepository.watchAccountConsent(uid);
}
