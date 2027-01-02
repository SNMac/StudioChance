import 'package:flutter_test/flutter_test.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/domain/entities/day_group.dart';
import 'package:studio_chance/domain/entities/headcount_rule.dart';
import 'package:studio_chance/domain/entities/price_breakdown.dart';
import 'package:studio_chance/domain/entities/price_setting.dart';
import 'package:studio_chance/domain/entities/time_slot.dart';
import 'package:studio_chance/common/enums/weekday.dart';

// 평일(월~금) 단일 DayGroup 설정 — 시간 지정 예약 테스트용
PriceSetting _makeWeekdaySetting({
  required int price,
  bool isHourly = true,
  bool isPerPerson = false,
  bool isAllDay = false,
  int startTime = 0,
  int endTime = 1440,
  int headcountBase = 999,
  int headcountExtraPrice = 0,
  bool isHeadcountPerPerson = true,
  bool isHeadcountHourly = true,
}) {
  return PriceSetting(
    dayGroups: [
      DayGroup(
        days: [
          Weekday.monday,
          Weekday.tuesday,
          Weekday.wednesday,
          Weekday.thursday,
          Weekday.friday,
        ],
        headcountRule: HeadcountRule(
          headcountBase: headcountBase,
          headcountExtraPrice: headcountExtraPrice,
          isHeadcountHourly: isHeadcountHourly,
          isHeadcountPerPerson: isHeadcountPerPerson,
        ),
        timeSlots: [
          TimeSlot(
            isAllDay: isAllDay,
            startTime: startTime,
            endTime: endTime,
            price: price,
            isHourly: isHourly,
            isPerPerson: isPerPerson,
          ),
        ],
      ),
    ],
  );
}

// 평일 DayGroup + 주말 DayGroup — isAllDay 다일 경계 테스트용
PriceSetting _makeWeekendSplitSetting({
  required int weekdayPrice,
  required int weekendPrice,
  bool isHourly = false,
  int weekdayHeadcountBase = 999,
  int weekdayHeadcountExtraPrice = 0,
  int weekendHeadcountBase = 999,
  int weekendHeadcountExtraPrice = 0,
  bool isHeadcountPerPerson = true,
  bool isHeadcountHourly = false,
}) {
  return PriceSetting(
    dayGroups: [
      DayGroup(
        days: [
          Weekday.monday,
          Weekday.tuesday,
          Weekday.wednesday,
          Weekday.thursday,
          Weekday.friday,
        ],
        headcountRule: HeadcountRule(
          headcountBase: weekdayHeadcountBase,
          headcountExtraPrice: weekdayHeadcountExtraPrice,
          isHeadcountHourly: isHeadcountHourly,
          isHeadcountPerPerson: isHeadcountPerPerson,
        ),
        timeSlots: [
          TimeSlot(
            isAllDay: true,
            startTime: 0,
            endTime: 1440,
            price: weekdayPrice,
            isHourly: isHourly,
            isPerPerson: false,
          ),
        ],
      ),
      DayGroup(
        days: [Weekday.saturday, Weekday.sunday],
        headcountRule: HeadcountRule(
          headcountBase: weekendHeadcountBase,
          headcountExtraPrice: weekendHeadcountExtraPrice,
          isHeadcountHourly: isHeadcountHourly,
          isHeadcountPerPerson: isHeadcountPerPerson,
        ),
        timeSlots: [
          TimeSlot(
            isAllDay: true,
            startTime: 0,
            endTime: 1440,
            price: weekendPrice,
            isHourly: isHourly,
            isPerPerson: false,
          ),
        ],
      ),
    ],
  );
}

// 평일 DayGroup + Weekday.holiday DayGroup — isHoliday 콜백 테스트용
PriceSetting _makeHolidaySplitSetting({
  required int weekdayPrice,
  required int holidayPrice,
  bool isAllDay = false,
  bool isHourly = false,
  int startTime = 0,
  int endTime = 1440,
}) {
  return PriceSetting(
    dayGroups: [
      DayGroup(
        days: [
          Weekday.monday,
          Weekday.tuesday,
          Weekday.wednesday,
          Weekday.thursday,
          Weekday.friday,
        ],
        headcountRule: HeadcountRule(
          headcountBase: 999,
          headcountExtraPrice: 0,
          isHeadcountHourly: false,
          isHeadcountPerPerson: false,
        ),
        timeSlots: [
          TimeSlot(
            isAllDay: isAllDay,
            startTime: startTime,
            endTime: endTime,
            price: weekdayPrice,
            isHourly: isHourly,
            isPerPerson: false,
          ),
        ],
      ),
      DayGroup(
        days: [Weekday.holiday],
        headcountRule: HeadcountRule(
          headcountBase: 999,
          headcountExtraPrice: 0,
          isHeadcountHourly: false,
          isHeadcountPerPerson: false,
        ),
        timeSlots: [
          TimeSlot(
            isAllDay: isAllDay,
            startTime: startTime,
            endTime: endTime,
            price: holidayPrice,
            isHourly: isHourly,
            isPerPerson: false,
          ),
        ],
      ),
    ],
  );
}

void main() {
  // 기준 날짜: 2026-05-18 월요일(weekday=1), 2026-05-15 금요일(weekday=5),
  //           2026-05-16 토요일(weekday=6), 2026-05-17 일요일(weekday=7)

  group('calculatePrice — 시간 지정 예약 기본', () {
    test('단일 슬롯 내 예약 — isHourly=false (고정 요금)', () {
      final setting = _makeWeekdaySetting(price: 50000, isHourly: false);
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18, 10, 0),
        end: DateTime(2026, 5, 18, 14, 0),
        headCount: 1,
      );
      expect(result, 50000);
    });

    test('단일 슬롯 내 예약 — isPerPerson=true', () {
      final setting = _makeWeekdaySetting(
        price: 5000,
        isHourly: true,
        isPerPerson: true,
      );
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18, 10, 0),
        end: DateTime(2026, 5, 18, 11, 0),
        headCount: 3,
      );
      expect(result, 15000); // 5,000 × 1h × 3명
    });

    test('다중 슬롯 경계 걸침 — 11:55~16:05', () {
      // 슬롯 A: 10:00(600)~14:00(840) @ 8,000/h
      // 슬롯 B: 14:00(840)~18:00(1080) @ 12,000/h
      final setting = PriceSetting(
        dayGroups: [
          DayGroup(
            days: [Weekday.monday],
            headcountRule: HeadcountRule(
              headcountBase: 999,
              headcountExtraPrice: 0,
              isHeadcountHourly: true,
              isHeadcountPerPerson: true,
            ),
            timeSlots: [
              TimeSlot(
                isAllDay: false,
                startTime: 600,
                endTime: 840,
                price: 8000,
                isHourly: true,
                isPerPerson: false,
              ),
              TimeSlot(
                isAllDay: false,
                startTime: 840,
                endTime: 1080,
                price: 12000,
                isHourly: true,
                isPerPerson: false,
              ),
            ],
          ),
        ],
      );
      // 슬롯 A 겹침: 715~840 = 125min → (8000 × 125/60).round() = 16667
      // 슬롯 B 겹침: 840~965 = 125min → (12000 × 125/60).round() = 25000
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18, 11, 55),
        end: DateTime(2026, 5, 18, 16, 5),
        headCount: 1,
      );
      expect(result, 16667 + 25000); // 41667
    });

    test('끝 시간 00:00 자정 — 1440분으로 처리', () {
      // 22:00~00:00(자정): 2시간
      final setting = _makeWeekdaySetting(price: 10000, isHourly: true);
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18, 22, 0),
        end: DateTime(2026, 5, 19, 0, 0), // rawEnd=0 → 1440
        headCount: 1,
      );
      expect(result, 20000); // 10,000 × 2h
    });

    test('DayGroup 미매칭 → 0 반환', () {
      // 평일 설정에서 토요일 예약
      final setting = _makeWeekdaySetting(price: 10000, isHourly: true);
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 16, 10, 0), // 토요일
        end: DateTime(2026, 5, 16, 12, 0),
        headCount: 1,
      );
      expect(result, 0);
    });

    test('하루종일 시간대는 시간 지정 예약에 이용한 시간만큼 적용된다', () {
      // 입력 폼은 하루종일을 켜도 숨긴 시작·종료 시간(06:00~18:00)을 그대로 저장한다
      final setting = _makeWeekdaySetting(
        price: 9000,
        isAllDay: true,
        startTime: 360,
        endTime: 1080,
      );
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18, 17, 0),
        end: DateTime(2026, 5, 18, 20, 0),
        headCount: 1,
      );
      expect(result, 27000); // 9,000 × 3시간
    });

    test('하루종일 시간대가 1회 요금이면 시간 지정 예약도 이용 시간과 관계없이 한 번 받는다', () {
      final setting = _makeWeekdaySetting(
        price: 100000,
        isHourly: false,
        isAllDay: true,
      );
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18, 10, 0),
        end: DateTime(2026, 5, 18, 12, 0),
        headCount: 1,
      );
      expect(result, 100000);
    });
  });

  group('calculatePrice — 인원 추가 요금 (HeadcountRule)', () {
    test('isPerPerson=false, isHourly=false → extraPrice 단일 추가', () {
      final setting = _makeWeekdaySetting(
        price: 10000,
        isHourly: false,
        headcountBase: 2,
        headcountExtraPrice: 5000,
        isHeadcountPerPerson: false,
        isHeadcountHourly: false,
      );
      // 3명 → extraPeople=1, extraCharge=5000 (고정)
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18, 10, 0),
        end: DateTime(2026, 5, 18, 12, 0),
        headCount: 3,
      );
      expect(result, 15000); // 10,000 + 5,000
    });

    test('isPerPerson=true, isHourly=false → extraPrice × extraPeople', () {
      final setting = _makeWeekdaySetting(
        price: 10000,
        isHourly: false,
        headcountBase: 2,
        headcountExtraPrice: 3000,
        isHeadcountPerPerson: true,
        isHeadcountHourly: false,
      );
      // 5명 → extraPeople=3, extraCharge=3,000×3=9,000
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18, 10, 0),
        end: DateTime(2026, 5, 18, 12, 0),
        headCount: 5,
      );
      expect(result, 19000); // 10,000 + 9,000
    });

    test(
      'isPerPerson=false, isHourly=true → (extraPrice × totalHours).round()',
      () {
        final setting = _makeWeekdaySetting(
          price: 10000,
          isHourly: true,
          headcountBase: 2,
          headcountExtraPrice: 2000,
          isHeadcountPerPerson: false,
          isHeadcountHourly: true,
        );
        // 3명, 3시간 → extraPeople=1, extraCharge=(2,000×3).round()=6,000
        final result = setting.calculatePrice(
          start: DateTime(2026, 5, 18, 10, 0),
          end: DateTime(2026, 5, 18, 13, 0),
          headCount: 3,
        );
        expect(result, 36000); // 30,000 + 6,000
      },
    );

    test('isPerPerson=true, isHourly=true → (extraPrice × extraPeople × totalHours).round()', () {
      final setting = _makeWeekdaySetting(
        price: 10000,
        isHourly: true,
        headcountBase: 2,
        headcountExtraPrice: 1000,
        isHeadcountPerPerson: true,
        isHeadcountHourly: true,
      );
      // 4명, 2시간 → extraPeople=2, extraCharge=(1,000×2×2).round()=4,000
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18, 10, 0),
        end: DateTime(2026, 5, 18, 12, 0),
        headCount: 4,
      );
      expect(result, 24000); // 20,000 + 4,000
    });

    test('headCount ≤ headcountBase → extraCharge = 0', () {
      final setting = _makeWeekdaySetting(
        price: 10000,
        isHourly: true,
        headcountBase: 5,
        headcountExtraPrice: 2000,
        isHeadcountPerPerson: true,
        isHeadcountHourly: true,
      );
      // 3명 (≤ 기준 5명) → extraPeople=0, extraCharge=0
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18, 10, 0),
        end: DateTime(2026, 5, 18, 11, 0),
        headCount: 3,
      );
      expect(result, 10000); // 추가 요금 없음
    });
  });

  // 이미 저장된 요금표에 입력하지 않은 값(emptyValue)이 남아 있어도 음수 요금이 나오지 않아야 한다
  group('breakdownPrice — 입력하지 않은 요금', () {
    final monday = DateTime(2026, 1, 5);

    test('요금이 없는 시간대는 요금 설정이 없는 시간대로 남기고 인원 추가 요금도 받지 않는다', () {
      final breakdown =
          _makeWeekdaySetting(
            price: emptyValue,
            headcountBase: 1,
            headcountExtraPrice: 1000,
          ).breakdownPrice(
            start: monday.add(const Duration(hours: 10)),
            end: monday.add(const Duration(hours: 12)),
            headCount: 3,
          );

      expect(breakdown.total, 0);
      expect(breakdown.days.single.items, [
        const PriceItem.unpriced(startMinute: 600, endMinute: 720),
      ]);
    });

    test('하루종일 예약도 음수 요금이 되지 않는다', () {
      final price = _makeWeekdaySetting(price: emptyValue).calculatePrice(
        start: monday,
        end: monday.add(const Duration(days: 1)),
        headCount: 3,
        isAllDay: true,
      );

      expect(price, 0);
    });

    for (final (:base, :extraPrice) in [
      (base: emptyValue, extraPrice: 1000),
      (base: 1, extraPrice: emptyValue),
      (base: emptyValue, extraPrice: emptyValue),
    ]) {
      test('기준 인원 $base, 추가 인원 요금 $extraPrice이면 시간대 요금만 받는다', () {
        final price =
            _makeWeekdaySetting(
              price: 10000,
              headcountBase: base,
              headcountExtraPrice: extraPrice,
            ).calculatePrice(
              start: monday.add(const Duration(hours: 10)),
              end: monday.add(const Duration(hours: 12)),
              headCount: 3,
            );

        expect(price, 20000);
      });
    }
  });

  group('isValid', () {
    test('인원별 요금과 시간대 요금을 모두 입력했으면 통과한다 (0원 포함)', () {
      expect(_makeWeekdaySetting(price: 0).isValid, isTrue);
    });

    test('시간대 요금, 기준 인원, 추가 인원 요금 중 하나라도 입력하지 않았으면 걸린다', () {
      expect(_makeWeekdaySetting(price: emptyValue).isValid, isFalse);
      expect(
        _makeWeekdaySetting(price: 0, headcountBase: emptyValue).isValid,
        isFalse,
      );
      expect(
        _makeWeekdaySetting(price: 0, headcountExtraPrice: emptyValue).isValid,
        isFalse,
      );
    });

    test('시작이 끝과 같거나 늦은 시간대가 있으면 걸린다', () {
      PriceSetting setting(int start, int end, {bool isAllDay = false}) =>
          _makeWeekdaySetting(
            price: 0,
            startTime: start,
            endTime: end,
            isAllDay: isAllDay,
          );

      expect(setting(1410, 30).isValid, isFalse);
      expect(setting(600, 600).isValid, isFalse);
      // 저장된 끝 시간 0은 하루의 끝이다
      expect(setting(1380, 0).isValid, isTrue);
      // 하루종일이면 시작·끝 시간을 쓰지 않는다
      expect(setting(1410, 30, isAllDay: true).isValid, isTrue);
    });

    test('요일을 고르지 않은 그룹은 검사하지 않는다', () {
      expect(PriceSetting.empty().isValid, isTrue);
    });

    test('여러 그룹 중 하나라도 어기면 걸린다', () {
      final setting = PriceSetting(
        dayGroups: [
          ..._makeWeekdaySetting(price: 10000).dayGroups,
          DayGroup.empty().copyWith(days: [Weekday.sunday]),
        ],
      );

      expect(setting.isValid, isFalse);
    });
  });

  group('calculatePrice — 하루종일 예약', () {
    test('단일 하루, isHourly=false → price', () {
      final setting = _makeWeekdaySetting(
        price: 100000,
        isHourly: false,
        isAllDay: true,
      );
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18),
        end: DateTime(2026, 5, 19),
        headCount: 1,
        isAllDay: true,
      );
      expect(result, 100000);
    });

    test('단일 하루, isPerPerson=true → price × headCount', () {
      final setting = _makeWeekdaySetting(
        price: 20000,
        isHourly: false,
        isPerPerson: true,
        isAllDay: true,
      );
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18),
        end: DateTime(2026, 5, 19),
        headCount: 4,
        isAllDay: true,
      );
      expect(result, 80000); // 20,000 × 4명
    });

    test('다일(2일), isHourly=true → price × 24 × 2', () {
      final setting = _makeWeekdaySetting(
        price: 5000,
        isHourly: true,
        isAllDay: true,
      );
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18), // 월요일
        end: DateTime(2026, 5, 20), // 수요일 (2일: 월, 화)
        headCount: 1,
        isAllDay: true,
      );
      expect(result, 240000); // 5,000 × 24 × 2
    });

    test('하루종일 시간대가 없으면 시간대별 요금을 시간만큼 받는다', () {
      final setting = _makeWeekdaySetting(
        price: 10000,
        startTime: 540, // 09:00
        endTime: 1080, // 18:00
      );
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18),
        end: DateTime(2026, 5, 19),
        headCount: 1,
        isAllDay: true,
      );
      expect(result, 90000); // 10,000 × 9시간
    });

    test('다일, HeadcountRule이 날짜별 DayGroup에서 각각 적용됨', () {
      // 평일: 50,000원 + 추가 1,000원/인, 주말: 80,000원 + 추가 2,000원/인
      // (isHeadcountHourly=false, isHeadcountPerPerson=true, headcountBase=2)
      final setting = _makeWeekendSplitSetting(
        weekdayPrice: 50000,
        weekendPrice: 80000,
        isHourly: false,
        weekdayHeadcountBase: 2,
        weekdayHeadcountExtraPrice: 1000,
        weekendHeadcountBase: 2,
        weekendHeadcountExtraPrice: 2000,
        isHeadcountPerPerson: true,
        isHeadcountHourly: false,
      );
      // 3명 → extraPeople=1
      // 금: 50,000 + 1,000×1 = 51,000
      // 토: 80,000 + 2,000×1 = 82,000
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 15), // 금요일
        end: DateTime(2026, 5, 17), // 2일: 금, 토
        headCount: 3,
        isAllDay: true,
      );
      expect(result, 133000); // 51,000 + 82,000
    });
  });

  // 미국 동부의 서머타임 전환일로 하루가 23·25시간이다.
  // `TZ=America/New_York fvm flutter test <이 파일>`로 확인한다
  group('서머타임 전환일을 낀 하루종일 예약', () {
    for (final (name, dates, end) in [
      (
        '시작',
        [DateTime(2027, 3, 13), DateTime(2027, 3, 14), DateTime(2027, 3, 15)],
        DateTime(2027, 3, 16),
      ),
      (
        '끝',
        [DateTime(2027, 11, 6), DateTime(2027, 11, 7), DateTime(2027, 11, 8)],
        DateTime(2027, 11, 9),
      ),
    ]) {
      test('서머타임 $name: 예약한 날짜를 빠짐없이 자정으로 돌려준다', () {
        expect(
          pricedDatesOf(start: dates.first, end: end, isAllDay: true),
          dates,
        );
      });

      test('서머타임 $name: 토·일·월 요금을 하루씩 받는다', () {
        final price =
            _makeWeekendSplitSetting(
              weekdayPrice: 50000,
              weekendPrice: 80000,
            ).calculatePrice(
              start: dates.first,
              end: end,
              headCount: 1,
              isAllDay: true,
            );

        expect(price, 210000); // 80,000 × 2 + 50,000
      });
    }
  });

  // 한국 시간대에서는 늘 통과한다. `TZ=America/New_York fvm flutter test <이 파일>`로 확인한다
  group('서머타임 전환일의 시간 지정 예약은 시계 시각으로 계산한다', () {
    TimeSlot hourlySlot(int startHour, int endHour, int price) => TimeSlot(
      isAllDay: false,
      startTime: startHour * 60,
      endTime: endHour * 60,
      price: price,
      isHourly: true,
      isPerPerson: false,
    );
    // 기준 인원 2명, 넘으면 시간당 100원
    final setting = PriceSetting(
      dayGroups: [
        DayGroup(
          days: [Weekday.saturday, Weekday.sunday],
          headcountRule: const HeadcountRule(
            headcountBase: 2,
            headcountExtraPrice: 100,
            isHeadcountHourly: true,
            isHeadcountPerPerson: false,
          ),
          timeSlots: [
            hourlySlot(0, 10, 1000),
            hourlySlot(10, 12, 10000),
            hourlySlot(12, 24, 2000),
          ],
        ),
      ],
    );

    for (final (name, year, month, day) in [
      ('평소 일요일', 2027, 3, 7),
      ('서머타임이 시작하는 일요일', 2027, 3, 14),
      ('서머타임이 끝나는 일요일', 2027, 11, 7),
    ]) {
      test('$name 10~12시는 그 시간대의 요금을 받는다', () {
        final price = setting.calculatePrice(
          start: DateTime(year, month, day, 10),
          end: DateTime(year, month, day, 12),
          headCount: 1,
        );

        expect(price, 20000); // 10,000 × 2시간
      });

      test('전날 22시부터 $name 12시까지는 날짜별로 나눠 받는다', () {
        final breakdown = setting.breakdownPrice(
          start: DateTime(year, month, day - 1, 22),
          end: DateTime(year, month, day, 12),
          headCount: 1,
        );

        expect(
          [for (final pricedDay in breakdown.days) pricedDay.subtotal],
          [4000, 30000], // 2,000 × 2시간, 1,000 × 10시간 + 10,000 × 2시간
        );
      });

      // 전환 시각(02:00)을 걸치면 실제로 지난 시간은 3시간이나 5시간이다
      test('$name 0~4시는 시간대 요금과 시간당 인원 추가 요금을 네 시간만큼 받는다', () {
        final price = setting.calculatePrice(
          start: DateTime(year, month, day),
          end: DateTime(year, month, day, 4),
          headCount: 3,
        );

        expect(price, 4400); // (1,000 + 100) × 4시간
      });
    }
  });

  group('calculatePrice — isHoliday 콜백', () {
    test('isHoliday를 생략하면 모든 날짜가 공휴일이 아닌 것으로 처리된다', () {
      final setting = _makeHolidaySplitSetting(
        weekdayPrice: 10000,
        holidayPrice: 30000,
      );
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18, 10, 0), // 월요일
        end: DateTime(2026, 5, 18, 12, 0),
        headCount: 1,
      );
      expect(result, 10000);
    });

    test('다일 예약에서 isHoliday 콜백이 날짜별로 다르게 적용된다 (C-1 회귀 테스트)', () {
      // 이전 버그: 단일 bool이 모든 날짜에 일괄 적용되어 날짜별로 다른
      // 결과(평일 50,000 + 공휴일 90,000 = 140,000)를 만들 수 없었음
      final setting = _makeHolidaySplitSetting(
        weekdayPrice: 50000,
        holidayPrice: 90000,
        isAllDay: true,
      );
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 18), // 월요일
        end: DateTime(2026, 5, 20), // 2일: 5/18(월), 5/19(화)
        headCount: 1,
        isAllDay: true,
        isHoliday: (date) => date.day == 19, // 5/19(화)만 공휴일로 지정
      );
      expect(result, 140000); // 월 50,000(평일) + 화 90,000(공휴일)
    });

    test('공휴일 요일 그룹이 없으면 다일 예약의 공휴일 날짜도 실제 요일 요금을 적용한다', () {
      final setting = _makeWeekendSplitSetting(
        weekdayPrice: 50000,
        weekendPrice: 80000,
      );
      final result = setting.calculatePrice(
        start: DateTime(2026, 5, 15), // 금요일
        end: DateTime(2026, 5, 17), // 2일: 5/15(금), 5/16(토)
        headCount: 1,
        isAllDay: true,
        isHoliday: (date) => date.day == 15, // 5/15(금)만 공휴일
      );
      expect(result, 130000); // 금 50,000(평일 그룹) + 토 80,000(주말 그룹)
    });
  });
}
