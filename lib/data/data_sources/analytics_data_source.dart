import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'analytics_data_source.g.dart';

abstract interface class AnalyticsDataSource {
  /// 이 기기의 수집을 켜거나 끈다. SDK가 저장하므로 앱을 다시 켜도 유지된다
  ///
  /// 한 번도 부르지 않은 기기는 꺼져 있다. AndroidManifest.xml과 Info.plist에서 기본값을 껐다 (ADR-0010)
  Future<void> setCollectionEnabled(bool isEnabled);
}

class AnalyticsFirebaseDataSource implements AnalyticsDataSource {
  final FirebaseAnalytics _analytics;

  AnalyticsFirebaseDataSource(this._analytics);

  @override
  Future<void> setCollectionEnabled(bool isEnabled) =>
      _analytics.setAnalyticsCollectionEnabled(isEnabled);
}

@Riverpod(keepAlive: true)
AnalyticsDataSource analyticsDataSource(Ref ref) {
  return AnalyticsFirebaseDataSource(FirebaseAnalytics.instance);
}
