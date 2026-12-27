import 'package:fpdart/fpdart.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/utils/exception_utils.dart';
import 'package:studio_chance/data/data_sources/analytics_data_source.dart';
import 'package:studio_chance/domain/repository_interfaces/analytics_repository.dart';

part 'analytics_repository_impl.g.dart';

class AnalyticsRepositoryImpl implements AnalyticsRepository {
  final Logger _logger = Logger();
  final AnalyticsDataSource _analyticsDataSource;

  AnalyticsRepositoryImpl({required this._analyticsDataSource});

  @override
  Future<Either<Exception, String>> getInstanceId() async {
    try {
      return right(await _analyticsDataSource.getInstanceId());
    } catch (e) {
      _logger.e('앱 설치 ID 조회 실패', error: e);
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, void>> setCollectionEnabled(bool isEnabled) async {
    try {
      await _analyticsDataSource.setCollectionEnabled(isEnabled);
      // 끈 뒤에 지운다. 먼저 지우면 그 사이에 모은 기록이 새 앱 설치 ID로 남는다
      if (!isEnabled) await _analyticsDataSource.resetData();
      _logger.i('사용 데이터 수집: ${isEnabled ? '켜짐' : '꺼짐'}');
      return right(null);
    } catch (e) {
      _logger.e('사용 데이터 수집 설정 실패', error: e);
      return left(toException(e));
    }
  }
}

@Riverpod(keepAlive: true)
AnalyticsRepository analyticsRepository(Ref ref) {
  return AnalyticsRepositoryImpl(
    analyticsDataSource: ref.watch(analyticsDataSourceProvider),
  );
}
