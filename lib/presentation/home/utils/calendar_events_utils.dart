import 'dart:math';

import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/reservation_summary.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_cell.dart';

/// 캘린더에 그릴 예약 — 월별 예약 목록을 합치고 [selectedStoreIds] 점포의 예약만 남긴다.
///
/// [monthly]의 null은 아직 한 번도 불러오지 못한 달이다. 호출부는 `AsyncValue.value`를 넘긴다:
/// 사용자·필터가 바뀌어 다시 구독하는 동안에도 직전 목록을 돌려주므로 캘린더가 비지 않는다.
/// 그 직전 목록에는 필터에서 방금 해제한 점포의 예약도 들어 있으므로 여기서 거른다.
///
/// 달 경계에 걸친 예약은 걸친 달마다 들어 있어 id로 하나만 남긴다.
List<Reservation> visibleReservationsOf(
  Iterable<List<Reservation>?> monthly, {
  required Set<String> selectedStoreIds,
}) => {
  for (final reservations in monthly)
    for (final r in reservations ?? const <Reservation>[])
      if (selectedStoreIds.contains(r.storeSummary.id)) r.id: r,
}.values.toList();

/// Reservation 목록을 화면 표시용 데이터 구조로 변환한다.
///
/// 반환: (ReservationDisplayData 목록, id → Reservation 맵, 날짜 → 종일 예약 수 맵)
///
/// 세 번째 맵은 종일 행 높이 계산용이다. 날짜 키는 자정으로 정규화되며,
/// [eventsForDate]의 종일 필터와 동일하게 예약이 걸친 날짜마다 센다.
/// 이미 도는 변환 루프에 편승시켜 호출부가 날짜마다 다시 스캔하지 않도록 한다.
(List<ReservationDisplayData>, Map<String, Reservation>, Map<DateTime, int>)
buildEventsFromReservations(List<Reservation> reservations) {
  final summaries = {
    for (final r in reservations)
      r.id: ReservationSummary(
        id: r.id,
        storeSummary: r.storeSummary,
        status: r.status,
        customerName: r.customerName,
        headCount: r.headCount,
        customerPhone: r.customerPhone,
        isAllDay: r.isAllDay,
        startTime: r.startTime,
        endTime: r.endTime,
        createdAt: r.createdAt,
      ),
  };

  final events = <ReservationDisplayData>[];
  final allDayCountByDate = <DateTime, int>{};

  for (final s in summaries.values) {
    events.add(ReservationDisplayData(summary: s));
    if (!s.isAllDay) continue;
    for (final date in _datesBetween(s.startTime, s.endTime)) {
      allDayCountByDate[date] = (allDayCountByDate[date] ?? 0) + 1;
    }
  }

  final reservationsMap = {for (final r in reservations) r.id: r};

  return (events, reservationsMap, allDayCountByDate);
}

/// 예약이 걸친 날짜들(자정). 자정에 끝나면 그날은 넣지 않는다. 종일 예약의 종료 시각도 마지막 날의
/// 다음 날 자정이다.
Iterable<DateTime> _datesBetween(DateTime start, DateTime end) sync* {
  var date = DateTime(start.year, start.month, start.day);
  do {
    yield date;
    date = DateTime(date.year, date.month, date.day + 1);
  } while (date.isBefore(end));
}

/// 날짜(자정)마다 그날 예약이 있는 점포의 색. 월간 캘린더가 점으로 그린다. 예약이 없는 날은 키가
/// 없다.
///
/// 점포를 쓰는 예약이 있는 날을 보여주므로 예약 취소는 뺀다. 순서는 [storeInfos](점포 목록)를
/// 따른다.
Map<DateTime, List<StoreColor>> reservationDotsByDate(
  List<Reservation> reservations, {
  required List<UserStoreInfo> storeInfos,
}) {
  final storeIdsByDate = <DateTime, Set<String>>{};
  for (final r in reservations) {
    if (r.status == ReservationStatus.canceled) continue;
    for (final date in _datesBetween(r.startTime, r.endTime)) {
      (storeIdsByDate[date] ??= {}).add(r.storeSummary.id);
    }
  }

  return {
    for (final MapEntry(key: date, value: storeIds) in storeIdsByDate.entries)
      date: [
        for (final info in storeInfos)
          if (storeIds.contains(info.id)) info.color,
      ],
  };
}

/// 특정 날짜에 표시할 이벤트를 필터링한다.
///
/// - [allDay]=true: 해당 날짜에 걸쳐있는 종일 이벤트만 반환. 시작일이 화면 밖일 수 있어
///   이어지는 날에도 연속 셀이 아니라 예약자 정보가 보이는 일반 셀로 표시한다
/// - [allDay]=false: 해당 날짜에 걸쳐있는 시간대 이벤트 반환 (자정 넘김 분할 포함)
List<ReservationDisplayData> eventsForDate(
  List<ReservationDisplayData> allEvents,
  DateTime date, {
  required bool allDay,
}) {
  final dateStart = DateTime(date.year, date.month, date.day);
  // 서머타임이 있는 시간대에서도 자정이 되도록 24시간을 더하지 않고 날짜로 만든다
  final dateMidnight = DateTime(date.year, date.month, date.day + 1);
  final result = <ReservationDisplayData>[];

  for (final e in allEvents) {
    if (e.summary.isAllDay != allDay) continue;

    if (allDay) {
      if (_datesBetween(
        e.summary.startTime,
        e.summary.endTime,
      ).contains(dateStart)) {
        result.add(e);
      }
      continue;
    }

    final start = e.summary.startTime;
    final end = e.summary.endTime;
    final continuesNextDay = end.isAfter(dateMidnight);

    // 이 날짜에 시작하는 이벤트
    if (start.year == date.year &&
        start.month == date.month &&
        start.day == date.day) {
      if (continuesNextDay) {
        result.add(
          ReservationDisplayData(
            summary: e.summary.copyWith(endTime: dateMidnight),
            continuesNextDay: true,
          ),
        );
      } else {
        result.add(e);
      }
      continue;
    }

    // 이전 날에 시작해서 이 날짜까지 이어지는 이벤트 → 연속 셀. 다음 날로도 이어지면 그날 끝에서
    // 자른다
    if (start.isBefore(dateStart) && end.isAfter(dateStart)) {
      result.add(
        ReservationDisplayData(
          summary: e.summary.copyWith(
            startTime: dateStart,
            endTime: continuesNextDay ? dateMidnight : end,
          ),
          isContinuation: true,
          continuesNextDay: continuesNextDay,
        ),
      );
    }
  }

  return result;
}

/// null을 가장 뒤로 보내는 널러블 DateTime 비교.
/// createdAt은 서버 타임스탬프가 아직 로컬에 반영되지 않으면 일시적으로 null일 수 있어
/// (예: 생성 직후) 방어적으로 처리한다.
int _compareNullableDateTime(DateTime? a, DateTime? b) {
  if (a == null && b == null) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  return a.compareTo(b);
}

/// 종일 이벤트를 배지 대표 이벤트 선정을 위해 정렬한다.
///
/// 정렬 우선순위: 시작 시각 → 종료 시각 → 생성 시각(createdAt) → 예약자명 → id
/// (모두 오름차순). 앞 기준이 동점일 때만 다음 기준으로 넘어가며, id까지 동점인
/// 경우는 사실상 없으므로 항상 결정적인 순서가 보장된다. 원본 리스트는 변경하지 않는다.
List<ReservationDisplayData> sortAllDayEventsForDisplay(
  List<ReservationDisplayData> events,
) {
  final sorted = [...events];
  sorted.sort((a, b) {
    final startCmp = a.summary.startTime.compareTo(b.summary.startTime);
    if (startCmp != 0) return startCmp;
    final endCmp = a.summary.endTime.compareTo(b.summary.endTime);
    if (endCmp != 0) return endCmp;
    final createdCmp = _compareNullableDateTime(
      a.summary.createdAt,
      b.summary.createdAt,
    );
    if (createdCmp != 0) return createdCmp;
    final nameCmp = a.summary.customerName.compareTo(b.summary.customerName);
    if (nameCmp != 0) return nameCmp;
    return a.summary.id.compareTo(b.summary.id);
  });
  return sorted;
}

/// 종일 행의 높이를 계산한다.
///
/// [dayCounts]는 화면에 보이는 날짜 열마다의 종일 이벤트 수 —
/// 열마다 높이가 다르면 행이 어긋나므로 가장 큰 높이로 통일한다.
///
/// 접혔거나 겹침이 없으면 1칸, 펼치면 [allDayMaxStackCount]칸까지만 늘어난다.
/// 그 이상인 날은 마지막 칸이 더 낮은 "+N건 더보기" 행([allDayMoreRowHeight])이 되므로,
/// 건수가 가장 많은 날이 가장 높은 것은 아니다.
double allDayRowHeightFor({
  required Iterable<int> dayCounts,
  required bool isExpanded,
}) {
  if (!isExpanded) return allDayRowHeight;
  return dayCounts.fold(allDayRowHeight, (height, count) {
    final needed = count > allDayMaxStackCount
        ? allDayRowHeight * (allDayMaxStackCount - 1) + allDayMoreRowHeight
        : allDayRowHeight * count;
    return max(height, needed);
  });
}
