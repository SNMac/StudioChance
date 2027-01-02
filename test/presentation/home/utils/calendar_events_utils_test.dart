import 'package:flutter_test/flutter_test.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/reservation_summary.dart';
import 'package:studio_chance/presentation/home/utils/calendar_events_utils.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_cell.dart';

import '../../../helpers/fake_entities.dart';

ReservationDisplayData _makeEvent({
  required String id,
  required DateTime start,
  required DateTime end,
  bool isAllDay = false,
  String customerName = '테스트',
  DateTime? createdAt,
}) {
  return ReservationDisplayData(
    summary: ReservationSummary(
      id: id,
      storeSummary: fakeStoreSummary,
      status: fakeReservation.status,
      customerName: customerName,
      headCount: 1,
      customerPhone: '010-0000-0000',
      isAllDay: isAllDay,
      startTime: start,
      endTime: end,
      createdAt: createdAt,
    ),
  );
}

void main() {
  final today = DateTime(2026, 5, 18);
  final tomorrow = today.add(const Duration(days: 1));
  final yesterday = today.subtract(const Duration(days: 1));

  // ===========================================================================
  // eventsForDate
  // ===========================================================================

  group('eventsForDate', () {
    test('해당 날짜의 이벤트를 반환한다', () {
      final event = _makeEvent(
        id: 'e1',
        start: today.add(const Duration(hours: 10)),
        end: today.add(const Duration(hours: 12)),
      );

      final result = eventsForDate([event], today, allDay: false);

      expect(result.length, 1);
      expect(result.first.summary.id, 'e1');
    });

    test('다른 날짜의 이벤트는 포함하지 않는다', () {
      final event = _makeEvent(
        id: 'e1',
        start: tomorrow.add(const Duration(hours: 10)),
        end: tomorrow.add(const Duration(hours: 12)),
      );

      final result = eventsForDate([event], today, allDay: false);

      expect(result, isEmpty);
    });

    test('이전 날 시작하여 오늘 이전에 끝난 이벤트는 반환하지 않는다', () {
      final event = _makeEvent(
        id: 'e1',
        start: yesterday.add(const Duration(hours: 10)),
        end: yesterday.add(const Duration(hours: 12)),
      );

      final result = eventsForDate([event], today, allDay: false);

      expect(result, isEmpty);
    });

    group('자정 넘김 이벤트', () {
      test('시작일에 continuesNextDay=true이고 endTime이 자정으로 클립된다', () {
        final midnight = DateTime(today.year, today.month, today.day + 1);
        final event = _makeEvent(
          id: 'e1',
          start: today.add(const Duration(hours: 22)),
          end: tomorrow.add(const Duration(hours: 2)),
        );

        final result = eventsForDate([event], today, allDay: false);

        expect(result.length, 1);
        expect(result.first.continuesNextDay, true);
        expect(result.first.isContinuation, false);
        expect(result.first.summary.endTime, midnight);
      });

      test('익일에 isContinuation=true이고 startTime이 자정으로 설정된다', () {
        final midnight = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
        final event = _makeEvent(
          id: 'e1',
          start: today.add(const Duration(hours: 22)),
          end: tomorrow.add(const Duration(hours: 2)),
        );

        final result = eventsForDate([event], tomorrow, allDay: false);

        expect(result.length, 1);
        expect(result.first.isContinuation, true);
        expect(result.first.continuesNextDay, false);
        expect(result.first.summary.startTime, midnight);
      });

      test('사흘에 걸치면 가운데 날은 그날 00:00~24:00으로 잘리고 양쪽으로 이어진다', () {
        final event = _makeEvent(
          id: 'e1',
          start: DateTime(2026, 5, 17, 14),
          end: DateTime(2026, 5, 19, 10),
        );

        final [first] = eventsForDate([event], yesterday, allDay: false);
        final [middle] = eventsForDate([event], today, allDay: false);
        final [last] = eventsForDate([event], tomorrow, allDay: false);

        expect(
          [
            for (final e in [first, middle, last])
              (
                e.summary.startTime,
                e.summary.endTime,
                e.isContinuation,
                e.continuesNextDay,
              ),
          ],
          [
            (DateTime(2026, 5, 17, 14), DateTime(2026, 5, 18), false, true),
            (DateTime(2026, 5, 18), DateTime(2026, 5, 19), true, true),
            (DateTime(2026, 5, 19), DateTime(2026, 5, 19, 10), true, false),
          ],
        );
      });

      test('이어진 날의 자정에 끝나면 다음 날로 이어지지 않는다', () {
        final event = _makeEvent(
          id: 'e1',
          start: DateTime(2026, 5, 17, 14),
          end: DateTime(2026, 5, 19),
        );

        final [last] = eventsForDate([event], today, allDay: false);

        expect(last.summary.endTime, DateTime(2026, 5, 19));
        expect(last.isContinuation, true);
        expect(last.continuesNextDay, false);
        expect(eventsForDate([event], tomorrow, allDay: false), isEmpty);
      });

      test('자정에 정확히 끝나는 이벤트는 continuesNextDay=false이다', () {
        final midnight = DateTime(today.year, today.month, today.day + 1);
        final event = _makeEvent(
          id: 'e1',
          start: today.add(const Duration(hours: 22)),
          end: midnight,
        );

        final result = eventsForDate([event], today, allDay: false);

        expect(result.length, 1);
        expect(result.first.continuesNextDay, false);
      });
    });

    group('종일 이벤트', () {
      test('allDay=true 요청 시 종일 이벤트만 반환한다', () {
        final allDayEvent = _makeEvent(
          id: 'allday',
          start: today,
          end: tomorrow,
          isAllDay: true,
        );
        final timedEvent = _makeEvent(
          id: 'timed',
          start: today.add(const Duration(hours: 10)),
          end: today.add(const Duration(hours: 12)),
        );

        final result = eventsForDate(
          [allDayEvent, timedEvent],
          today,
          allDay: true,
        );

        expect(result.length, 1);
        expect(result.first.summary.id, 'allday');
      });

      test('allDay=false 요청 시 종일 이벤트는 제외된다', () {
        final allDayEvent = _makeEvent(
          id: 'allday',
          start: today,
          end: tomorrow,
          isAllDay: true,
        );

        final result = eventsForDate([allDayEvent], today, allDay: false);

        expect(result, isEmpty);
      });

      test('다른 날짜의 종일 이벤트는 반환하지 않는다', () {
        final allDayEvent = _makeEvent(
          id: 'allday',
          start: tomorrow,
          end: tomorrow.add(const Duration(days: 1)),
          isAllDay: true,
        );

        final result = eventsForDate([allDayEvent], today, allDay: true);

        expect(result, isEmpty);
      });

      test('여러 날 종일 이벤트는 걸친 모든 날짜에 반환하고 종료일(다음 날 자정)은 제외한다', () {
        final start = DateTime(2026, 12, 31);
        final allDayEvent = _makeEvent(
          id: 'allday',
          start: start,
          end: DateTime(2027, 1, 3), // 12월 31일~1월 2일
          isAllDay: true,
        );

        final shownDates = [
          for (var day = 30; day <= 34; day++)
            if (eventsForDate(
              [allDayEvent],
              DateTime(2026, 12, day),
              allDay: true,
            ).isNotEmpty)
              DateTime(2026, 12, day),
        ];

        expect(shownDates, [
          DateTime(2026, 12, 31),
          DateTime(2027),
          DateTime(2027, 1, 2),
        ]);
      });
    });
  });

  // ===========================================================================
  // buildEventsFromReservations
  // ===========================================================================

  group('buildEventsFromReservations', () {
    test('ReservationSummary 필드가 Reservation의 해당 필드와 일치한다', () {
      final reservation = fakeReservation.copyWith(
        createdAt: DateTime(2026, 4, 30, 9, 0),
      );
      final (events, _, _) = buildEventsFromReservations([reservation]);

      final summary = events.first.summary;
      expect(summary.id, reservation.id);
      expect(summary.storeSummary, reservation.storeSummary);
      expect(summary.status, reservation.status);
      expect(summary.customerName, reservation.customerName);
      expect(summary.headCount, reservation.headCount);
      expect(summary.customerPhone, reservation.customerPhone);
      expect(summary.isAllDay, reservation.isAllDay);
      expect(summary.startTime, reservation.startTime);
      expect(summary.endTime, reservation.endTime);
      expect(summary.createdAt, reservation.createdAt);
    });

    test('여러 날 종일 예약은 걸친 날짜마다 센다', () {
      final twoDays = fakeReservation.copyWith(
        id: 'two-days',
        isAllDay: true,
        startTime: DateTime(2026, 12, 24),
        endTime: DateTime(2026, 12, 26), // 24일~25일
      );
      final secondDay = fakeReservation.copyWith(
        id: 'second-day',
        isAllDay: true,
        startTime: DateTime(2026, 12, 25, 9), // 자정이 아니어도 그날로 센다
        endTime: DateTime(2026, 12, 26),
      );

      final (_, _, allDayCounts) = buildEventsFromReservations([
        twoDays,
        secondDay,
      ]);

      expect(allDayCounts, {
        DateTime(2026, 12, 24): 1,
        DateTime(2026, 12, 25): 2,
      });
    });

    test('시간대 예약은 날짜별 종일 건수에 포함하지 않는다', () {
      final day = DateTime(2026, 8, 25);
      final timed = fakeReservation.copyWith(
        id: 'timed',
        isAllDay: false,
        startTime: day.add(const Duration(hours: 10)),
        endTime: day.add(const Duration(hours: 12)),
      );

      final (_, _, allDayCounts) = buildEventsFromReservations([timed]);

      expect(allDayCounts[day], isNull);
    });

    test('여러 Reservation 입력 시 모두 변환된다', () {
      final r1 = fakeReservation.copyWith(id: 'res-001');
      final r2 = fakeReservation.copyWith(id: 'res-002');

      final (events, map, _) = buildEventsFromReservations([r1, r2]);

      expect(events.length, 2);
      expect(map.length, 2);
      expect(map.containsKey('res-001'), true);
      expect(map.containsKey('res-002'), true);
    });
  });

  // ===========================================================================
  // sortAllDayEventsForDisplay
  // ===========================================================================

  group('sortAllDayEventsForDisplay', () {
    test('시작 시각이 빠른 이벤트가 먼저 온다', () {
      final later = _makeEvent(
        id: 'later',
        start: today.add(const Duration(hours: 2)),
        end: today.add(const Duration(hours: 3)),
        isAllDay: true,
      );
      final earlier = _makeEvent(
        id: 'earlier',
        start: today,
        end: today.add(const Duration(hours: 1)),
        isAllDay: true,
      );

      final result = sortAllDayEventsForDisplay([later, earlier]);

      expect(result.map((e) => e.summary.id).toList(), ['earlier', 'later']);
    });

    test('시작 시각이 같으면 종료 시각이 빠른 이벤트가 먼저 온다', () {
      final long = _makeEvent(
        id: 'long',
        start: today,
        end: today.add(const Duration(days: 2)),
        isAllDay: true,
      );
      final short = _makeEvent(
        id: 'short',
        start: today,
        end: today.add(const Duration(days: 1)),
        isAllDay: true,
      );

      final result = sortAllDayEventsForDisplay([long, short]);

      expect(result.map((e) => e.summary.id).toList(), ['short', 'long']);
    });

    test('시작·종료 시각이 같으면 생성 시각(createdAt) 오름차순으로 정렬한다 (이름보다 우선)', () {
      final later = _makeEvent(
        id: 'later',
        start: today,
        end: today.add(const Duration(days: 1)),
        isAllDay: true,
        customerName: '가가', // 이름만 보면 later가 먼저 와야 하지만 createdAt이 우선한다
        createdAt: today.add(const Duration(hours: 2)),
      );
      final earlier = _makeEvent(
        id: 'earlier',
        start: today,
        end: today.add(const Duration(days: 1)),
        isAllDay: true,
        customerName: '나나',
        createdAt: today.add(const Duration(hours: 1)),
      );

      final result = sortAllDayEventsForDisplay([later, earlier]);

      expect(result.map((e) => e.summary.id).toList(), ['earlier', 'later']);
    });

    test('시작·종료 시각·생성 시각이 같으면 예약자명 오름차순으로 정렬한다', () {
      final bravo = _makeEvent(
        id: 'bravo',
        start: today,
        end: today.add(const Duration(days: 1)),
        isAllDay: true,
        customerName: '나나',
        createdAt: today,
      );
      final alpha = _makeEvent(
        id: 'alpha',
        start: today,
        end: today.add(const Duration(days: 1)),
        isAllDay: true,
        customerName: '가가',
        createdAt: today,
      );

      final result = sortAllDayEventsForDisplay([bravo, alpha]);

      expect(result.map((e) => e.summary.id).toList(), ['alpha', 'bravo']);
    });

    test('createdAt이 null인 이벤트는 뒤로 밀린다 (이름 순서와 무관)', () {
      final withCreatedAt = _makeEvent(
        id: 'withCreatedAt',
        start: today,
        end: today.add(const Duration(days: 1)),
        isAllDay: true,
        customerName: '나나', // 이름만 보면 뒤에 와야 하지만 createdAt 존재 여부가 우선한다
        createdAt: today,
      );
      final withoutCreatedAt = _makeEvent(
        id: 'withoutCreatedAt',
        start: today,
        end: today.add(const Duration(days: 1)),
        isAllDay: true,
        customerName: '가가',
      );

      final result = sortAllDayEventsForDisplay([
        withoutCreatedAt,
        withCreatedAt,
      ]);

      expect(result.map((e) => e.summary.id).toList(), [
        'withCreatedAt',
        'withoutCreatedAt',
      ]);
    });

    test('원본 리스트를 변경하지 않는다', () {
      final a = _makeEvent(
        id: 'a',
        start: today.add(const Duration(hours: 5)),
        end: today.add(const Duration(hours: 6)),
        isAllDay: true,
      );
      final b = _makeEvent(
        id: 'b',
        start: today,
        end: today.add(const Duration(hours: 1)),
        isAllDay: true,
      );
      final original = [a, b];

      sortAllDayEventsForDisplay(original);

      expect(original.map((e) => e.summary.id).toList(), ['a', 'b']);
    });

    test('시작 시각과 기간이 모두 같으면 id 오름차순으로 정렬한다', () {
      final b = _makeEvent(
        id: 'b',
        start: today,
        end: today.add(const Duration(days: 1)),
        isAllDay: true,
      );
      final a = _makeEvent(
        id: 'a',
        start: today,
        end: today.add(const Duration(days: 1)),
        isAllDay: true,
      );

      final result = sortAllDayEventsForDisplay([b, a]);

      expect(result.map((e) => e.summary.id).toList(), ['a', 'b']);
    });
  });

  // ===========================================================================
  // allDayRowHeightFor
  // ===========================================================================

  group('allDayRowHeightFor', () {
    test('겹침이 없으면 펼침 여부와 무관하게 1칸이다', () {
      expect(
        allDayRowHeightFor(dayCounts: [0, 0, 0], isExpanded: true),
        allDayRowHeight,
      );
      expect(
        allDayRowHeightFor(dayCounts: [0, 1, 0], isExpanded: true),
        allDayRowHeight,
      );
    });

    test('접힘 상태는 겹침이 많아도 1칸이다', () {
      expect(
        allDayRowHeightFor(dayCounts: [0, 5, 0], isExpanded: false),
        allDayRowHeight,
      );
    });

    test('펼침 상태는 겹침 수만큼 칸이 늘어난다', () {
      expect(
        allDayRowHeightFor(dayCounts: [0, 2, 0], isExpanded: true),
        allDayRowHeight * 2,
      );
      expect(
        allDayRowHeightFor(dayCounts: [0, 3, 0], isExpanded: true),
        allDayRowHeight * 3,
      );
    });

    test('최대 칸 수를 넘으면 마지막 칸은 더보기 행 높이이고 더 늘어나지 않는다', () {
      final capped =
          allDayRowHeight * (allDayMaxStackCount - 1) + allDayMoreRowHeight;
      expect(
        allDayRowHeightFor(dayCounts: [0, 4, 0], isExpanded: true),
        capped,
      );
      expect(
        allDayRowHeightFor(dayCounts: [0, 20, 0], isExpanded: true),
        capped,
      );
    });

    // 더 많은 날(4건)이 더 낮으므로 최대 건수로 계산하면 3건인 날의 마지막 예약이 잘린다
    test('4건 이상인 날과 3건인 날이 함께 보이면 3건이 다 들어가는 높이다', () {
      expect(
        allDayRowHeightFor(dayCounts: [4, 3, 0], isExpanded: true),
        allDayRowHeight * 3,
      );
    });
  });

  group('visibleReservationsOf', () {
    final storeA = fakeReservation.copyWith(id: 'a1');
    final storeB = fakeReservation.copyWith(
      id: 'b1',
      storeSummary: fakeStoreSummary.copyWith(id: 'store-b'),
    );

    test('여러 달의 예약을 합치고 아직 불러오지 못한 달은 건너뛴다', () {
      final visible = visibleReservationsOf(
        [
          [storeA],
          null,
          [storeB],
        ],
        selectedStoreIds: {fakeStoreSummary.id, 'store-b'},
      );

      expect(visible.map((r) => r.id), ['a1', 'b1']);
    });

    test('달 경계에 걸쳐 두 달에 모두 들어 있는 예약은 하나만 남긴다', () {
      final visible = visibleReservationsOf(
        [
          [storeA],
          [storeA, storeB],
        ],
        selectedStoreIds: {fakeStoreSummary.id, 'store-b'},
      );

      expect(visible.map((r) => r.id), ['a1', 'b1']);
    });

    test('필터에서 해제한 점포의 예약은 새 데이터가 오기 전이라도 뺀다', () {
      // 필터를 바꾸면 예약 구독을 다시 여는 동안 직전 목록(해제한 점포 포함)이 남아 있다
      final visible = visibleReservationsOf(
        [
          [storeA, storeB],
        ],
        selectedStoreIds: {fakeStoreSummary.id},
      );

      expect(visible.map((r) => r.id), ['a1']);
    });
  });

  // ===========================================================================
  // reservationDotsByDate
  // ===========================================================================

  group('reservationDotsByDate', () {
    final storeInfos = [
      for (final (id, color) in [
        ('a', StoreColor.red),
        ('b', StoreColor.blue),
        ('c', StoreColor.green),
        ('d', StoreColor.blue),
      ])
        fakeUser.storeInfos.first.copyWith(id: id, color: color),
    ];

    Reservation reservation(
      String storeId,
      DateTime start,
      DateTime end, {
      ReservationStatus status = ReservationStatus.confirmed,
      bool isAllDay = false,
    }) => fakeReservation.copyWith(
      id: '$storeId-$start-$status',
      storeSummary: fakeStoreSummary.copyWith(id: storeId),
      startTime: start,
      endTime: end,
      status: status,
      isAllDay: isAllDay,
    );

    Map<DateTime, List<StoreColor>> dotsOf(List<Reservation> reservations) =>
        reservationDotsByDate(reservations, storeInfos: storeInfos);

    final day = DateTime(2026, 5, 18);
    DateTime at(int dayOffset, [int hour = 0]) =>
        DateTime(2026, 5, 18 + dayOffset, hour);

    test('한 점포에 예약이 여러 건이어도 점은 하나다', () {
      final dots = dotsOf([
        reservation('a', at(0, 10), at(0, 11)),
        reservation('a', at(0, 12), at(0, 13)),
      ]);

      expect(dots[day], [StoreColor.red]);
      expect(dots.keys, [day]);
    });

    test('예약한 순서와 관계없이 점포 목록 순서로 두고, 색이 같은 점포는 점도 둘이다', () {
      final dots = dotsOf([
        reservation('d', at(0, 9), at(0, 10)),
        reservation('b', at(0, 11), at(0, 12)),
        reservation('a', at(0, 13), at(0, 14)),
      ]);

      expect(dots[day], [StoreColor.red, StoreColor.blue, StoreColor.blue]);
    });

    test('입금 대기는 넣고 예약 취소는 뺀다', () {
      final dots = dotsOf([
        reservation(
          'a',
          at(0, 10),
          at(0, 11),
          status: ReservationStatus.canceled,
        ),
        reservation(
          'b',
          at(0, 10),
          at(0, 11),
          status: ReservationStatus.pending,
        ),
        reservation(
          'a',
          at(1, 10),
          at(1, 11),
          status: ReservationStatus.canceled,
        ),
      ]);

      expect(dots[day], [StoreColor.blue]);
      expect(dots[at(1)], isNull);
    });

    test('여러 날에 걸친 예약은 걸친 날마다 둔다', () {
      final dots = dotsOf([reservation('a', at(0, 22), at(2, 2))]);

      expect(dots.keys, [at(0), at(1), at(2)]);
    });

    test('자정에 끝나는 예약은 다음 날에 두지 않는다', () {
      expect(dotsOf([reservation('a', at(0, 22), at(1))]).keys, [at(0)]);
      expect(dotsOf([reservation('a', at(0), at(2), isAllDay: true)]).keys, [
        at(0),
        at(1),
      ]);
    });
  });
}
