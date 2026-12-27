import 'package:fpdart/fpdart.dart';
import 'package:studio_chance/domain/repository_interfaces/analytics_repository.dart';

/// 기기의 Analytics 수집 설정을 흉내 낸다. 실제 SDK처럼 바꾸기 전까지 마지막 값이 유지되고,
/// 수집을 끄면 앱 설치 ID가 새로 바뀐다
class FakeAnalyticsRepository implements AnalyticsRepository {
  FakeAnalyticsRepository({this.isCollecting = false});

  bool isCollecting;
  int _resetCount = 0;

  String get instanceId => 'instance-$_resetCount';

  @override
  Future<Either<Exception, String>> getInstanceId() async => right(instanceId);

  @override
  Future<Either<Exception, void>> setCollectionEnabled(bool isEnabled) async {
    isCollecting = isEnabled;
    if (!isEnabled) {
      await null; // 멈춘 다음에 ID를 바꾼다
      _resetCount++;
    }
    return right(null);
  }
}
