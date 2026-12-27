import 'package:flutter_test/flutter_test.dart';
import 'package:studio_chance/data/data_sources/analytics_data_source.dart';
import 'package:studio_chance/data/repositories/analytics_repository_impl.dart';

import '../../helpers/either_expectations.dart';

/// Analytics SDK처럼 켜져 있는 동안 기록을 쌓고, 기록을 지우면 앱 설치 ID를 새로 만든다
class _FakeAnalyticsSdk implements AnalyticsDataSource {
  bool isCollecting = true;
  int unsentEventCount = 0;
  int _resetCount = 0;

  void logEvent() {
    if (isCollecting) unsentEventCount++;
  }

  @override
  Future<String> getInstanceId() async => 'instance-$_resetCount';

  @override
  Future<void> setCollectionEnabled(bool isEnabled) async =>
      isCollecting = isEnabled;

  @override
  Future<void> resetData() async {
    unsentEventCount = 0;
    _resetCount++;
    // 지우는 동안에도 앱은 계속 쓰인다
    logEvent();
  }
}

void main() {
  test('수집을 끄면 기기에 남은 기록이 없고 앱 설치 ID가 바뀐다', () async {
    final sdk = _FakeAnalyticsSdk()..logEvent();
    final repository = AnalyticsRepositoryImpl(analyticsDataSource: sdk);
    final before = expectRight(await repository.getInstanceId());

    expectRight(await repository.setCollectionEnabled(false));

    expect(sdk.unsentEventCount, 0);
    expect(expectRight(await repository.getInstanceId()), isNot(before));
  });

  test('수집을 켤 때는 기록과 앱 설치 ID를 그대로 둔다', () async {
    final sdk = _FakeAnalyticsSdk()..logEvent();
    final repository = AnalyticsRepositoryImpl(analyticsDataSource: sdk);
    final before = expectRight(await repository.getInstanceId());

    expectRight(await repository.setCollectionEnabled(true));

    expect(sdk.unsentEventCount, 1);
    expect(expectRight(await repository.getInstanceId()), before);
  });
}
