import 'package:fpdart/fpdart.dart';
import 'package:studio_chance/domain/repository_interfaces/analytics_repository.dart';

/// 기기의 Analytics 수집 설정을 흉내 낸다. 실제 SDK처럼 바꾸기 전까지 마지막 값이 유지된다
class FakeAnalyticsRepository implements AnalyticsRepository {
  FakeAnalyticsRepository({this.isCollecting = false});

  bool isCollecting;

  @override
  Future<Either<Exception, void>> setCollectionEnabled(bool isEnabled) async {
    isCollecting = isEnabled;
    return right(null);
  }
}
