import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:studio_chance/domain/entities/holiday_calendar.dart';
import 'package:studio_chance/domain/entities/price_breakdown.dart';
import 'package:studio_chance/domain/entities/price_setting.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/entities/store_member_info.dart';
import 'package:studio_chance/domain/entities/store_summary.dart';
import 'package:studio_chance/common/enums/payment_method.dart';
import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/utils/date_time_calendar_days.dart';
import 'package:studio_chance/common/utils/date_time_clamp.dart';
import 'package:studio_chance/constants/data_constants.dart';

part 'reservation.freezed.dart';

@freezed
abstract class Reservation with _$Reservation {
  const factory Reservation({
    required String id,
    required StoreSummary storeSummary,
    required StoreMemberInfo writer,
    required ReservationStatus status,
    required String customerName,
    required int headCount,
    required String customerPhone,
    required String memo,
    required bool isAllDay,
    required DateTime startTime,
    required DateTime endTime,
    required ReservationPlatform platform,
    required PaymentMethod paymentMethod,
    required int calculatedPrice,
    required int priceAdjustment,
    required int totalPrice,
    String? spaceOptionId,

    /// 가격 계산에 쓴 요금표 스냅샷.
    ///
    /// 예약 수정 시 점포의 현재 요금이 아니라 이 요금표로 재계산하므로, 점포 요금이
    /// 바뀌어도 예약 가격이 저절로 바뀌지 않는다. null이면 스냅샷이 없는 예약
    /// (점포에 공간이 없었거나 스냅샷 도입 전 예약)이다.
    PriceSetting? priceSetting,

    /// 가격 계산 때 공휴일로 판정한 날짜들의 스냅샷 (`yyyy-MM-dd`).
    ///
    /// 공휴일 달력이 바뀌어도(임시공휴일 지정, 예측 공휴일 교체) 예약 가격이 저절로
    /// 바뀌지 않게 한다 (ADR-0003). 판정한 날짜 범위는 이 예약의 [pricedDatesOf]이므로
    /// 공휴일이 아닌 날짜는 담지 않는다. null이면 스냅샷이 없는 예약이다.
    List<String>? holidayDates,
    DateTime? createdAt,
  }) = _Reservation;
}

extension ReservationPriceSnapshot on Reservation {
  /// 이 예약(저장된 상태)의 요금표를 [edited]의 가격 계산에 그대로 쓸 수 있는지 여부.
  ///
  /// 저장된 요금표가 있고 점포·공간이 같을 때만 유지한다. 점포·공간이 바뀌면 저장된
  /// 요금표는 다른 공간의 것이므로 현재 요금표를 써야 한다. 점포는 표시 정보(이름·색상)가
  /// 아닌 id로 비교한다.
  ///
  /// 예약 수정 UseCase와 상세 모달이 이 규칙을 공유해야 화면 가격과 저장 가격이 일치한다 (D12).
  bool keepsPriceSettingFor(Reservation edited) {
    return priceSetting != null &&
        storeSummary.id == edited.storeSummary.id &&
        spaceOptionId == edited.spaceOptionId;
  }

  /// [PriceSetting.calculatePrice]가 공휴일 여부를 판단하는 이 예약의 날짜들.
  List<DateTime> get pricedDates =>
      pricedDatesOf(start: startTime, end: endTime, isAllDay: isAllDay);

  /// [pricedDates]의 연도들 — 가격 계산에 필요한 공휴일 달력 범위.
  Set<int> get pricedYears =>
      pricedYearsOf(start: startTime, end: endTime, isAllDay: isAllDay);

  /// 이 예약(저장된 상태)을 [edited]로 수정할 때 공휴일 스냅샷을 따르는 날짜 키들.
  ///
  /// 요금표를 유지하는 수정([keepsPriceSettingFor])이고 스냅샷이 있으면 이 예약이
  /// 판정했던 날짜들([pricedDates])이고, 아니면 비어 있다(모든 날짜를 현재 공휴일 달력으로 판정).
  Set<String> holidaySnapshotKeysFor(Reservation edited) {
    if (holidayDates == null || !keepsPriceSettingFor(edited)) return const {};
    return pricedDates.map(holidayDateKey).toSet();
  }

  /// 이 예약(저장된 상태)을 [edited]로 수정할 때 쓸 날짜별 공휴일 판정.
  ///
  /// [holidaySnapshotKeysFor]에 든 날짜는 공휴일 스냅샷을 따르고, 그 밖의 날짜
  /// (날짜를 옮긴 경우 등)는 [current]를 따른다.
  bool Function(DateTime date) holidayCheckerFor(
    Reservation edited,
    HolidayCalendar current,
  ) {
    final snapshotKeys = holidaySnapshotKeysFor(edited);
    final snapshot = holidayDates ?? const [];
    return (date) {
      final key = holidayDateKey(date);
      return snapshotKeys.contains(key)
          ? snapshot.contains(key)
          : current.isHolidayForPricing(date);
    };
  }

  /// [isHoliday]로 판정했을 때 이 예약의 공휴일 스냅샷 — 공휴일인 날짜 키만 담는다.
  List<String> holidayDatesWith(bool Function(DateTime date) isHoliday) {
    return pricedDates.where(isHoliday).map(holidayDateKey).toList();
  }

  /// 저장된 요금([calculatedPrice])의 계산 내역. 저장된 요금과 합계가 같을 때만 돌려준다.
  ///
  /// 요금표 스냅샷이 없는 예약이거나, 저장한 뒤 요금 계산 방식이 바뀌어 같은 요금표로도 다른
  /// 금액이 나오면 null이다. 저장된 요금과 다른 내역을 보여주지 않기 위함이다.
  PriceBreakdown? get savedPriceBreakdown {
    final breakdown = priceSetting?.breakdownPrice(
      start: startTime,
      end: endTime,
      headCount: headCount,
      isAllDay: isAllDay,
      isHoliday: holidayCheckerFor(this, const HolidayCalendar()),
    );
    return breakdown?.total == calculatedPrice ? breakdown : null;
  }

  /// [edited]로 수정할 때 공휴일 스냅샷을 따르는 날짜 중 [current]와 판정이 다른 날짜가
  /// 있는지 여부. '현재 요금 적용'을 제안할지 판단하는 데 쓴다.
  ///
  /// 스냅샷을 따르지 않는 날짜는 어차피 [current]로 계산하므로 비교하지 않는다.
  /// [current]가 모르는 연도의 날짜도 비교하지 않는다.
  bool holidaysDifferFromCurrent(Reservation edited, HolidayCalendar current) {
    final snapshotKeys = holidaySnapshotKeysFor(edited);
    final snapshot = holidayDates ?? const [];
    return edited.pricedDates.any((date) {
      final key = holidayDateKey(date);
      final currentJudgement = current.isHoliday(date);
      return snapshotKeys.contains(key) &&
          currentJudgement != null &&
          currentJudgement != snapshot.contains(key);
    });
  }
}

/// 예약할 수 있는 입실·퇴실 시각의 범위 (모두 포함). 캘린더에서 볼 수 없는 날짜에는 예약을 만들지
/// 않는다. 마지막 날의 자정에 끝나는 예약도 있으므로 퇴실은 그다음 날 00:00까지 받는다
final DateTime earliestReservationStart = calendarStart;
final DateTime latestReservationStart = calendarEnd.subtract(
  const Duration(minutes: 1),
);
final DateTime earliestReservationEnd = calendarStart.add(
  const Duration(minutes: 1),
);
final DateTime latestReservationEnd = calendarEnd;

/// 입실을 [start]로 늦춰 퇴실과 같거나 지났을 때 새로 잡을 퇴실. 하루종일이면 하루, 아니면 한 시간
/// 뒤다
DateTime pushedReservationEnd(DateTime start, {required bool isAllDay}) =>
    (isAllDay ? start.addCalendarDays(1) : start.add(const Duration(hours: 1)))
        .clampTo(earliestReservationEnd, latestReservationEnd);

/// 퇴실을 [end]로 앞당겨 입실과 같거나 이를 때 새로 잡을 입실. [pushedReservationEnd]와 간격이 같다
DateTime pushedReservationStart(DateTime end, {required bool isAllDay}) =>
    (isAllDay
            ? end.addCalendarDays(-1)
            : end.subtract(const Duration(hours: 1)))
        .clampTo(earliestReservationStart, latestReservationStart);

/// 하루종일 예약의 입실·퇴실 시각. [start]의 날짜부터 [end]까지 쓰는 날짜를 하루 단위로 잡는다.
///
/// 퇴실은 마지막 날의 다음 날 자정이다 (iCal 관례). [end]가 없거나 [start]의 날짜를 넘지 않으면
/// 하루로 본다.
({DateTime start, DateTime end}) allDayRangeOf({
  required DateTime start,
  DateTime? end,
}) {
  final firstDay = DateTime(start.year, start.month, start.day);
  final nextDay = DateTime(start.year, start.month, start.day + 1);
  if (end == null || !end.isAfter(nextDay)) {
    return (start: firstDay, end: nextDay);
  }
  final endDay = DateTime(end.year, end.month, end.day);
  return (
    start: firstDay,
    end: end.isAfter(endDay)
        ? DateTime(end.year, end.month, end.day + 1)
        : endDay,
  );
}

/// 예약 시간이 겹치는지 판정하는 규칙.
///
/// `spaceOptions`는 이 예약 점포의 공간 목록이다. 공간이 비어 있거나 점포에서 지운 공간의 예약은
/// 화면의 공간 이름·요금 계산과 같이 첫 번째 공간의 예약으로 본다 ([SpaceOptionLookup.spaceFor]).
extension ReservationOverlap on Reservation {
  /// [other]와 같은 점포의 같은 공간을 같은 시간에 쓰는지 여부.
  ///
  /// 종료 시각은 이용 시간에 넣지 않으므로 앞 예약이 끝나는 시각에 시작하면 겹치지 않는다.
  /// 취소한 예약과 자기 자신은 겹치지 않는 것으로 본다.
  bool overlapsWith(Reservation other, List<SpaceOption> spaceOptions) =>
      id != other.id &&
      status != ReservationStatus.canceled &&
      other.status != ReservationStatus.canceled &&
      startTime.isBefore(other.endTime) &&
      other.startTime.isBefore(endTime) &&
      _usesSameSpaceAs(other, spaceOptions);

  /// [original]을 이 예약으로 고칠 때 겹치는 예약이 있는지 확인해야 하는지 여부.
  ///
  /// 시간·점포·공간을 바꾸거나 취소한 예약을 되살릴 때만 확인한다. 이미 겹친 예약에서 메모처럼
  /// 관계없는 값만 고칠 때마다 다시 묻지 않게 한다.
  bool needsOverlapCheckFrom(
    Reservation original,
    List<SpaceOption> spaceOptions,
  ) =>
      original.status == ReservationStatus.canceled ||
      !startTime.isAtSameMomentAs(original.startTime) ||
      !endTime.isAtSameMomentAs(original.endTime) ||
      !_usesSameSpaceAs(original, spaceOptions);

  bool _usesSameSpaceAs(Reservation other, List<SpaceOption> spaceOptions) =>
      storeSummary.id == other.storeSummary.id &&
      spaceOptions.spaceFor(spaceOptionId)?.id ==
          spaceOptions.spaceFor(other.spaceOptionId)?.id;
}
