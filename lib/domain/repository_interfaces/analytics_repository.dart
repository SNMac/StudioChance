import 'package:fpdart/fpdart.dart';

abstract interface class AnalyticsRepository {
  /// 이 기기의 앱 설치 ID. 이 기기에서 모은 사용 데이터를 가리킨다
  Future<Either<Exception, String>> getInstanceId();

  /// 이 기기의 사용 데이터 수집을 켜거나 끈다. 앱을 다시 켜도 유지된다
  ///
  /// 끄면 기기에 남은 기록도 지우므로, 다시 켜면 새 앱 설치 ID로 시작한다
  Future<Either<Exception, void>> setCollectionEnabled(bool isEnabled);
}
