import 'package:fpdart/fpdart.dart';

abstract interface class AnalyticsRepository {
  /// 이 기기의 사용 데이터 수집을 켜거나 끈다. 앱을 다시 켜도 유지된다
  Future<Either<Exception, void>> setCollectionEnabled(bool isEnabled);
}
