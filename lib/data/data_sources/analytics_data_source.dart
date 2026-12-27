import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'analytics_data_source.g.dart';

abstract interface class AnalyticsDataSource {
  /// 이 기기의 수집을 켜거나 끈다. SDK가 저장하므로 앱을 다시 켜도 유지된다
  ///
  /// 한 번도 부르지 않은 기기는 꺼져 있다. AndroidManifest.xml과 Info.plist에서 기본값을 껐다 (ADR-0010)
  Future<void> setCollectionEnabled(bool isEnabled);

  /// 이 기기의 앱 설치 ID. 수집을 꺼 두어도 있다
  Future<String> getInstanceId();

  /// 아직 보내지 않은 것까지 이 기기에 남은 기록을 지우고 앱 설치 ID를 새로 만든다
  Future<void> resetData();
}

class AnalyticsFirebaseDataSource implements AnalyticsDataSource {
  final FirebaseAnalytics _analytics;

  AnalyticsFirebaseDataSource(this._analytics);

  @override
  Future<void> setCollectionEnabled(bool isEnabled) =>
      _analytics.setAnalyticsCollectionEnabled(isEnabled);

  @override
  Future<String> getInstanceId() async =>
      await _analytics.appInstanceId ??
      (throw Exception('Analytics 앱 설치 ID를 받지 못했습니다'));

  @override
  Future<void> resetData() => _analytics.resetAnalyticsData();
}

@Riverpod(keepAlive: true)
AnalyticsDataSource analyticsDataSource(Ref ref) {
  return AnalyticsFirebaseDataSource(FirebaseAnalytics.instance);
}
