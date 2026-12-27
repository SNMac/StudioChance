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
  Future<Either<Exception, void>> setCollectionEnabled(bool isEnabled) async {
    try {
      await _analyticsDataSource.setCollectionEnabled(isEnabled);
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
