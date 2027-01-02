import 'package:flutter_test/flutter_test.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/common/enums/weekday.dart';
import 'package:studio_chance/domain/entities/day_group.dart';
import 'package:studio_chance/domain/entities/headcount_rule.dart';
import 'package:studio_chance/domain/entities/holiday_calendar.dart';
import 'package:studio_chance/domain/entities/price_setting.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/entities/time_slot.dart';

import '../../helpers/fake_entities.dart';

void main() {
  group('keepsPriceSettingFor', () {
    const snapshot = PriceSetting(dayGroups: []);
    final saved = fakeReservation.copyWith(
      spaceOptionId: 'space-a',
      priceSetting: snapshot,
    );

    test('점포·공간이 같으면 저장된 요금표를 유지한다', () {
      final edited = saved.copyWith(
        headCount: 3,
        startTime: DateTime(2026, 5, 1, 9),
        memo: '메모 변경',
      );

      expect(saved.keepsPriceSettingFor(edited), isTrue);
    });

    test('점포 표시 정보(이름·색상)만 다르면 같은 점포로 본다', () {
      final edited = saved.copyWith(
        storeSummary: fakeStoreSummary.copyWith(
          name: '다른 이름',
          color: StoreColor.red,
        ),
      );

      expect(saved.keepsPriceSettingFor(edited), isTrue);
    });

    test('공간이 바뀌면 유지하지 않는다', () {
      final edited = saved.copyWith(spaceOptionId: 'space-b');

      expect(saved.keepsPriceSettingFor(edited), isFalse);
    });

    test('점포가 바뀌면 유지하지 않는다', () {
      final edited = saved.copyWith(
        storeSummary: fakeStoreSummary.copyWith(id: 'store-other'),
      );

      expect(saved.keepsPriceSettingFor(edited), isFalse);
    });

    test('저장된 요금표가 없으면 유지하지 않는다', () {
      final noSnapshot = saved.copyWith(priceSetting: null);

      expect(noSnapshot.keepsPriceSettingFor(noSnapshot), isFalse);
    });
  });

  group('holidayCheckerFor', () {
    // 2026-05-01(금) 10~12시 예약. 저장 당시 5/1을 공휴일로 계산했다
    final saved = fakeReservation.copyWith(
      spaceOptionId: 'space-a',
      priceSetting: const PriceSetting(dayGroups: []),
      holidayDates: ['2026-05-01'],
    );
    // 현재 공휴일 달력에서는 5/1이 공휴일이 아니고 5/8이 공휴일이다
    const current = HolidayCalendar(
      daysByYear: {
        2026: {
          '2026-05-08': ['임시공휴일'],
        },
      },
    );

    test('같은 날 안에서 시간만 바꾸면 저장된 공휴일 판정을 쓴다', () {
      final edited = saved.copyWith(
        startTime: DateTime(2026, 5, 1, 14),
        endTime: DateTime(2026, 5, 1, 16),
      );

      final isHoliday = saved.holidayCheckerFor(edited, current);

      expect(isHoliday(DateTime(2026, 5, 1)), isTrue);
    });

    test('저장된 예약 기간 밖으로 옮긴 날짜는 현재 공휴일 달력으로 판정한다', () {
      final edited = saved.copyWith(
        startTime: DateTime(2026, 5, 8, 10),
        endTime: DateTime(2026, 5, 8, 12),
      );

      final isHoliday = saved.holidayCheckerFor(edited, current);

      expect(isHoliday(DateTime(2026, 5, 8)), isTrue);
    });

    test('공간이 바뀌면 저장된 기간 안의 날짜도 현재 공휴일 달력으로 판정한다', () {
      final edited = saved.copyWith(spaceOptionId: 'space-b');

      final isHoliday = saved.holidayCheckerFor(edited, current);

      expect(isHoliday(DateTime(2026, 5, 1)), isFalse);
    });

    test('공휴일 스냅샷이 없으면 현재 공휴일 달력으로 판정한다', () {
      final noSnapshot = saved.copyWith(holidayDates: null);

      final isHoliday = noSnapshot.holidayCheckerFor(noSnapshot, current);

      expect(isHoliday(DateTime(2026, 5, 1)), isFalse);
    });

    test('현재 공휴일 달력에 없는 연도는 공휴일이 아닌 것으로 판정한다', () {
      final edited = saved.copyWith(
        startTime: DateTime(2052, 1, 1, 10),
        endTime: DateTime(2052, 1, 1, 12),
      );

      final isHoliday = saved.holidayCheckerFor(edited, current);

      expect(isHoliday(DateTime(2052, 1, 1)), isFalse);
    });
  });

  group('holidayDatesWith', () {
    test('하루종일 예약은 예약 기간 중 공휴일로 판정된 날짜만 담는다', () {
      final allDay = fakeReservation.copyWith(
        isAllDay: true,
        startTime: DateTime(2026, 5, 4),
        endTime: DateTime(2026, 5, 7), // 3일: 5/4, 5/5, 5/6
      );

      final dates = allDay.holidayDatesWith(
        (date) => date.day == 5 || date.day == 6,
      );

      expect(dates, ['2026-05-05', '2026-05-06']);
    });

    test('자정을 넘는 시간 지정 예약은 걸친 날짜를 모두 판정한다', () {
      // 밤샘 예약: 5/4 22시 ~ 5/5 02시. 5/5 새벽은 5/5의 요일 그룹으로 계산한다
      final overnight = fakeReservation.copyWith(
        startTime: DateTime(2026, 5, 4, 22),
        endTime: DateTime(2026, 5, 5, 2),
      );

      final dates = overnight.holidayDatesWith((date) => date.day == 5);

      expect(dates, ['2026-05-05']);
    });

    test('종료가 정확히 자정인 시간 지정 예약은 다음 날을 판정하지 않는다', () {
      final untilMidnight = fakeReservation.copyWith(
        startTime: DateTime(2026, 5, 4, 22),
        endTime: DateTime(2026, 5, 5),
      );

      final dates = untilMidnight.holidayDatesWith((date) => date.day == 5);

      expect(dates, isEmpty);
    });
  });

  group('holidaysDifferFromCurrent', () {
    final saved = fakeReservation.copyWith(
      spaceOptionId: 'space-a',
      priceSetting: const PriceSetting(dayGroups: []),
      holidayDates: [], // 5/1을 공휴일이 아닌 것으로 계산했다
    );

    test('저장된 판정과 현재 공휴일 달력이 다르면 true', () {
      const current = HolidayCalendar(
        daysByYear: {
          2026: {
            '2026-05-01': ['노동절'],
          },
        },
      );

      expect(saved.holidaysDifferFromCurrent(saved, current), isTrue);
    });

    test('저장된 판정과 현재 공휴일 달력이 같으면 false', () {
      const current = HolidayCalendar(daysByYear: {2026: {}});

      expect(saved.holidaysDifferFromCurrent(saved, current), isFalse);
    });

    test('현재 공휴일 달력이 모르는 연도는 다르다고 보지 않는다', () {
      final withHoliday = saved.copyWith(holidayDates: ['2026-05-01']);

      expect(
        withHoliday.holidaysDifferFromCurrent(
          withHoliday,
          const HolidayCalendar(),
        ),
        isFalse,
      );
    });

    test('요금표를 유지하지 않는 수정이면 false (어차피 현재 달력으로 계산한다)', () {
      const current = HolidayCalendar(
        daysByYear: {
          2026: {
            '2026-05-01': ['노동절'],
          },
        },
      );
      final edited = saved.copyWith(spaceOptionId: 'space-b');

      expect(saved.holidaysDifferFromCurrent(edited, current), isFalse);
    });
  });

  group('holidaySnapshotKeysFor', () {
    // 2026-05-04 ~ 05-06 하루종일 예약 (3일)
    final saved = fakeReservation.copyWith(
      spaceOptionId: 'space-a',
      priceSetting: const PriceSetting(dayGroups: []),
      holidayDates: ['2026-05-05'],
      isAllDay: true,
      startTime: DateTime(2026, 5, 4),
      endTime: DateTime(2026, 5, 7),
    );

    test('요금표를 유지하는 수정이면 저장된 예약 기간의 날짜들을 돌려준다', () {
      expect(saved.holidaySnapshotKeysFor(saved), {
        '2026-05-04',
        '2026-05-05',
        '2026-05-06',
      });
    });

    test('요금표를 유지하지 않는 수정이면 비어 있다', () {
      final edited = saved.copyWith(spaceOptionId: 'space-b');

      expect(saved.holidaySnapshotKeysFor(edited), isEmpty);
    });

    test('공휴일 스냅샷이 없으면 비어 있다', () {
      final noSnapshot = saved.copyWith(holidayDates: null);

      expect(noSnapshot.holidaySnapshotKeysFor(noSnapshot), isEmpty);
    });
  });

  group('savedPriceBreakdown', () {
    DayGroup group(Weekday day, int hourlyPrice) => DayGroup(
      days: [day],
      headcountRule: const HeadcountRule(
        headcountBase: 10,
        headcountExtraPrice: 0,
        isHeadcountHourly: false,
        isHeadcountPerPerson: false,
      ),
      timeSlots: [
        TimeSlot(
          isAllDay: false,
          startTime: 0,
          endTime: 1440,
          price: hourlyPrice,
          isHourly: true,
          isPerPerson: false,
        ),
      ],
    );
    // 2026-05-01(금) 10~12시 예약. 평일이면 20,000원, 공휴일이면 100,000원
    final saved = fakeReservation.copyWith(
      calculatedPrice: 20000,
      priceSetting: PriceSetting(
        dayGroups: [
          group(Weekday.friday, 10000),
          group(Weekday.holiday, 50000),
        ],
      ),
      holidayDates: [],
    );

    test('저장된 요금표와 공휴일 판정으로 저장된 요금의 내역을 만든다', () {
      final onHoliday = saved.copyWith(
        calculatedPrice: 100000,
        holidayDates: ['2026-05-01'],
      );

      expect(saved.savedPriceBreakdown?.total, 20000);
      expect(onHoliday.savedPriceBreakdown?.total, 100000);
    });

    test('저장된 요금표가 없으면 null', () {
      expect(saved.copyWith(priceSetting: null).savedPriceBreakdown, isNull);
    });

    test('다시 계산한 합계가 저장된 요금과 다르면 null', () {
      expect(saved.copyWith(calculatedPrice: 0).savedPriceBreakdown, isNull);
    });
  });

  test('pricedYears는 가격 계산에 쓰는 날짜들의 연도다 (연말을 넘는 하루종일 예약)', () {
    final yearEnd = fakeReservation.copyWith(
      isAllDay: true,
      startTime: DateTime(2026, 12, 31),
      endTime: DateTime(2027, 1, 2),
    );

    expect(yearEnd.pricedYears, {2026, 2027});
  });

  group('입실·퇴실이 함께 밀릴 때', () {
    for (final (name, start, end) in [
      ('연말', DateTime(2026, 12, 31), DateTime(2027)),
      // 아래 두 날짜는 미국 동부의 서머타임 전환일로 하루가 23·25시간이다.
      // `TZ=America/New_York fvm flutter test <이 파일>`로 확인한다
      ('서머타임이 시작하는 날', DateTime(2027, 3, 14), DateTime(2027, 3, 15)),
      ('서머타임이 끝나는 날', DateTime(2027, 11, 7), DateTime(2027, 11, 8)),
    ]) {
      test('하루종일이면 $name에도 자정부터 다음 날 자정까지다', () {
        expect(pushedReservationEnd(start, isAllDay: true), end);
        expect(pushedReservationStart(end, isAllDay: true), start);
      });
    }

    test('하루종일이 아니면 한 시간 간격이다', () {
      final start = DateTime(2026, 5, 31, 23, 30);
      final end = DateTime(2026, 6, 1, 0, 30);
      expect(pushedReservationEnd(start, isAllDay: false), end);
      expect(pushedReservationStart(end, isAllDay: false), start);
    });
  });

  group('allDayRangeOf', () {
    final day = DateTime(2026, 5, 31);
    final nextDay = DateTime(2026, 6, 1);
    final cases = <String, (DateTime, DateTime?, DateTime)>{
      '같은 날 끝나면 그날 하루다': (
        DateTime(2026, 5, 31, 9),
        DateTime(2026, 5, 31, 22),
        nextDay,
      ),
      '다음 날 자정에 끝나면 그날 하루다': (day, nextDay, nextDay),
      '퇴실이 없으면 입실한 날 하루다': (DateTime(2026, 5, 31, 9), null, nextDay),
      '퇴실이 입실보다 앞서면 입실한 날 하루다': (
        DateTime(2026, 5, 31, 9),
        DateTime(2026, 5, 30, 22),
        nextDay,
      ),
      '여러 날이면 마지막 날까지다': (
        DateTime(2026, 5, 31, 9),
        DateTime(2026, 6, 2, 22),
        DateTime(2026, 6, 3),
      ),
      '이미 하루 단위면 그대로다': (day, DateTime(2026, 6, 3), DateTime(2026, 6, 3)),
    };
    for (final MapEntry(key: name, value: (start, end, expectedEnd))
        in cases.entries) {
      test(name, () {
        expect(allDayRangeOf(start: start, end: end), (
          start: day,
          end: expectedEnd,
        ));
      });
    }
  });

  group('시간이 겹치는 예약', () {
    final spaceOptions = [
      for (final id in ['space-a', 'space-b'])
        SpaceOption(id: id, name: id, priceSetting: PriceSetting.empty()),
    ];
    // 공간 A, 6월 10일 10:00~12:00
    final saved = fakeReservation.copyWith(
      spaceOptionId: 'space-a',
      startTime: DateTime(2026, 6, 10, 10),
      endTime: DateTime(2026, 6, 10, 12),
    );
    final other = saved.copyWith(id: 'other');

    group('overlapsWith', () {
      final cases = <String, (Reservation, bool)>{
        '시간이 같으면 겹친다': (other, true),
        '일부만 겹쳐도 겹친다': (
          other.copyWith(
            startTime: DateTime(2026, 6, 10, 11),
            endTime: DateTime(2026, 6, 10, 13),
          ),
          true,
        ),
        '앞 예약이 끝나는 시각에 시작하면 겹치지 않는다': (
          other.copyWith(
            startTime: DateTime(2026, 6, 10, 12),
            endTime: DateTime(2026, 6, 10, 14),
          ),
          false,
        ),
        '뒤 예약이 시작하는 시각에 끝나면 겹치지 않는다': (
          other.copyWith(
            startTime: DateTime(2026, 6, 10, 8),
            endTime: DateTime(2026, 6, 10, 10),
          ),
          false,
        ),
        '전날 시작해 자정을 넘긴 예약과 겹친다': (
          other.copyWith(
            startTime: DateTime(2026, 6, 9, 22),
            endTime: DateTime(2026, 6, 10, 11),
          ),
          true,
        ),
        '그날의 하루종일 예약과 겹친다': (
          other.copyWith(
            isAllDay: true,
            startTime: DateTime(2026, 6, 10),
            endTime: DateTime(2026, 6, 11),
          ),
          true,
        ),
        '전날의 하루종일 예약과는 겹치지 않는다': (
          other.copyWith(
            isAllDay: true,
            startTime: DateTime(2026, 6, 9),
            endTime: DateTime(2026, 6, 10),
          ),
          false,
        ),
        '입금 대기 예약과도 겹친다': (
          other.copyWith(status: ReservationStatus.pending),
          true,
        ),
        '취소한 예약과는 겹치지 않는다': (
          other.copyWith(status: ReservationStatus.canceled),
          false,
        ),
        '다른 공간의 예약과는 겹치지 않는다': (
          other.copyWith(spaceOptionId: 'space-b'),
          false,
        ),
        '공간이 비어 있으면 첫 번째 공간의 예약으로 본다': (
          other.copyWith(spaceOptionId: null),
          true,
        ),
        '점포에서 지운 공간이면 첫 번째 공간의 예약으로 본다': (
          other.copyWith(spaceOptionId: 'deleted-space'),
          true,
        ),
        '다른 점포의 예약과는 겹치지 않는다': (
          other.copyWith(
            storeSummary: other.storeSummary.copyWith(id: 'other-store'),
          ),
          false,
        ),
        '자기 자신과는 겹치지 않는다': (saved.copyWith(memo: '새 메모'), false),
      };
      for (final MapEntry(key: name, value: (target, expected))
          in cases.entries) {
        test(name, () {
          expect(saved.overlapsWith(target, spaceOptions), expected);
          expect(target.overlapsWith(saved, spaceOptions), expected);
        });
      }

      test('공간이 비어 있어도 첫 번째가 아닌 공간의 예약과는 겹치지 않는다', () {
        expect(
          other
              .copyWith(spaceOptionId: null)
              .overlapsWith(
                saved.copyWith(spaceOptionId: 'space-b'),
                spaceOptions,
              ),
          false,
        );
      });
    });

    group('needsOverlapCheckFrom', () {
      final canceled = saved.copyWith(status: ReservationStatus.canceled);
      final cases = <String, (Reservation, Reservation, bool)>{
        '시간·점포·공간이 그대로면 확인하지 않는다': (
          saved,
          saved.copyWith(
            memo: '새 메모',
            headCount: 9,
            status: ReservationStatus.pending,
          ),
          false,
        ),
        '시작 시간을 바꾸면 확인한다': (
          saved,
          saved.copyWith(startTime: DateTime(2026, 6, 10, 9)),
          true,
        ),
        '종료 시간을 바꾸면 확인한다': (
          saved,
          saved.copyWith(endTime: DateTime(2026, 6, 10, 13)),
          true,
        ),
        '공간을 바꾸면 확인한다': (saved, saved.copyWith(spaceOptionId: 'space-b'), true),
        '점포를 바꾸면 확인한다': (
          saved,
          saved.copyWith(
            storeSummary: saved.storeSummary.copyWith(id: 'other-store'),
          ),
          true,
        ),
        '취소한 예약을 되살리면 확인한다': (canceled, saved, true),
        // 상세 화면은 공간이 비어 있으면 첫 번째 공간을 골라 둔다
        '비어 있던 공간이 첫 번째 공간으로 채워지기만 하면 확인하지 않는다': (
          saved.copyWith(spaceOptionId: null),
          saved,
          false,
        ),
      };
      for (final MapEntry(key: name, value: (original, edited, expected))
          in cases.entries) {
        test(name, () {
          expect(
            edited.needsOverlapCheckFrom(original, spaceOptions),
            expected,
          );
        });
      }
    });
  });
}
