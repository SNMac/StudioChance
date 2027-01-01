import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/domain/entities/holiday_calendar.dart';
import 'package:studio_chance/domain/use_cases/holiday_use_case_provider.dart';

part 'holiday_calendar_controller.freezed.dart';
part 'holiday_calendar_controller.g.dart';

@freezed
abstract class HolidayCalendarState with _$HolidayCalendarState {
  const HolidayCalendarState._();

  const factory HolidayCalendarState({
    @Default(HolidayCalendar()) HolidayCalendar calendar,

    /// 조회를 마친 연도 (성공·실패·문서 없음 모두 포함). 불러오는 중인 연도는 없다.
    @Default({}) Set<int> settledYears,
  }) = _HolidayCalendarState;

  /// [date]의 공휴일 여부를 조회까지 했는데도 확인하지 못했는지 여부.
  ///
  /// 읽기 실패와 공휴일 달력이 없는 연도(동기화 범위 밖)가 해당한다. 불러오는 중이면
  /// 곧 확인되므로 false다. 화면은 이 값으로 "공휴일 여부를 확인하지 못했다"는 안내를 띄운다.
  bool isUnconfirmed(DateTime date) =>
      settledYears.contains(date.year) && calendar.isHoliday(date) == null;
}

/// 예약 모달이 가격을 동기로 계산하고 캘린더가 공휴일을 표시할 수 있도록 공휴일 달력을 연도별로
/// 들고 있는 컨트롤러.
///
/// 홈 진입 시 올해·내년분을 미리 불러오고, 캘린더에서 다른 연도를 보거나 모달에서 고르면 그 연도를
/// [ensureYears]로 불러온다. Firestore 오프라인 캐시가 있어 대부분 바로 응답한다.
@Riverpod(keepAlive: true)
class HolidayCalendarController extends _$HolidayCalendarController {
  final Logger _logger = Logger();
  final Set<int> _loadingYears = {};
  final Set<int> _failedYears = {};

  @override
  HolidayCalendarState build() => const HolidayCalendarState();

  /// [years] 중 아직 조회하지 않았거나 읽기에 실패한 연도를 불러온다.
  ///
  /// 문서가 없던 연도(동기화 범위 밖)는 다시 조회하지 않는다 — 모달은 입력이 바뀔
  /// 때마다 호출하므로, 다시 조회하면 키 입력마다 네트워크 읽기가 일어난다.
  Future<void> ensureYears(Set<int> years) => _load(
    years
        .where(
          (year) =>
              !state.settledYears.contains(year) || _failedYears.contains(year),
        )
        .toSet(),
  );

  /// 읽지 못했던 연도를 다시 불러온다. 캘린더는 공휴일을 읽지 못해도 안내하지 않으므로, 앱을
  /// 다시 열거나 홈에 다시 들어올 때 부른다
  Future<void> retryFailedYears() => _load({..._failedYears});

  /// [years]를 이미 불러왔더라도 다시 조회한다.
  ///
  /// 앱을 켜둔 사이 서버 동기화로 공휴일 달력이 바뀌면(임시공휴일, 예측→공식 교체)
  /// 모달은 예전 달력으로, UseCase는 새 달력으로 계산해 화면 가격과 저장 가격이 어긋난다.
  /// 예약 모달을 열 때 호출해 공간 옵션을 새로 받는 것과 같은 수준으로 맞춘다.
  Future<void> refreshYears(Set<int> years) => _load(years);

  /// 연도마다 따로 조회한다. 오프라인에서는 기기에 받아 두지 않은 연도를 읽지 못하는데, 한 번에
  /// 조회하면 받아 둔 연도까지 함께 실패한다
  Future<void> _load(Set<int> years) => Future.wait([
    for (final year in years)
      if (!_loadingYears.contains(year)) _loadYear(year),
  ]);

  Future<void> _loadYear(int year) async {
    _loadingYears.add(year);
    final result = await ref
        .read(holidayUseCaseProvider)
        .getHolidayCalendar(years: {year});
    _loadingYears.remove(year);
    if (!ref.mounted) return;

    final calendar = result.fold(
      (error) {
        _logger.w('공휴일 달력 조회 실패 — year: $year', error: error);
        _failedYears.add(year);
        return state.calendar;
      },
      (loaded) {
        _failedYears.remove(year);
        // 다시 조회한 연도는 결과로 통째로 바꾼다 — 문서가 사라진 연도도 반영되도록
        return state.calendar.copyWith(
          daysByYear: {...state.calendar.daysByYear}
            ..remove(year)
            ..addAll(loaded.daysByYear),
        );
      },
    );
    state = state.copyWith(
      calendar: calendar,
      settledYears: {...state.settledYears, year},
    );
  }
}
