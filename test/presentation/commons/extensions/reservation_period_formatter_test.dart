import 'package:flutter_test/flutter_test.dart';

import 'package:studio_chance/presentation/commons/extensions/reservation_period_formatter.dart';

import '../../../helpers/fake_entities.dart';

void main() {
  String period(DateTime start, DateTime end, {bool isAllDay = false}) =>
      fakeReservation
          .copyWith(startTime: start, endTime: end, isAllDay: isAllDay)
          .noticePeriod;

  test('정각이면 분을 쓰지 않는다', () {
    expect(
      period(DateTime(2026, 5, 1, 14), DateTime(2026, 5, 1, 16)),
      '2026년 05월 01일 (금) 14시 ~ 16시 (2시간)',
    );
  });

  test('정각이 아니면 시각과 이용 시간에 분까지 쓴다', () {
    expect(
      period(DateTime(2026, 5, 1, 14, 30), DateTime(2026, 5, 1, 16)),
      '2026년 05월 01일 (금) 14시 30분 ~ 16시 (1시간 30분)',
    );
    expect(
      period(DateTime(2026, 5, 1, 10), DateTime(2026, 5, 1, 10, 30)),
      '2026년 05월 01일 (금) 10시 ~ 10시 30분 (30분)',
    );
    expect(
      period(DateTime(2026, 5, 1, 9, 5), DateTime(2026, 5, 1, 10, 5)),
      '2026년 05월 01일 (금) 09시 05분 ~ 10시 05분 (1시간)',
    );
  });

  test('자정을 넘기면 퇴실 날짜도 쓴다', () {
    expect(
      period(DateTime(2026, 5, 1, 22), DateTime(2026, 5, 2)),
      '2026년 05월 01일 (금) 22시 ~ 2026년 05월 02일 (토) 00시 (2시간)',
    );
    expect(
      period(DateTime(2026, 5, 1, 22, 30), DateTime(2026, 5, 2, 1, 15)),
      '2026년 05월 01일 (금) 22시 30분 ~ 2026년 05월 02일 (토) 01시 15분 '
      '(2시간 45분)',
    );
  });

  test('하루종일이면 시각 없이 마지막으로 쓰는 날까지 쓴다', () {
    expect(
      period(DateTime(2026, 5, 1), DateTime(2026, 5, 2), isAllDay: true),
      '2026년 05월 01일 (금) 하루종일',
    );
    expect(
      period(DateTime(2026, 5, 1), DateTime(2026, 5, 4), isAllDay: true),
      '2026년 05월 01일 (금) ~ 2026년 05월 03일 (일)',
    );
  });

  // 미국 동부의 서머타임 전환일로 하루가 23·25시간이다.
  // `TZ=America/New_York fvm flutter test <이 파일>`로 확인한다
  test('하루종일 예약이 서머타임 전환일에 끝나도 마지막으로 쓰는 날까지 쓴다', () {
    expect(
      period(DateTime(2027, 3, 12), DateTime(2027, 3, 15), isAllDay: true),
      '2027년 03월 12일 (금) ~ 2027년 03월 14일 (일)',
    );
    expect(
      period(DateTime(2027, 11, 7), DateTime(2027, 11, 8), isAllDay: true),
      '2027년 11월 07일 (일) 하루종일',
    );
  });

  test('서머타임 전환 시각을 걸쳐도 이용 시간은 시계에 보이는 시각의 차이다', () {
    expect(
      period(DateTime(2027, 3, 14, 1), DateTime(2027, 3, 14, 4)),
      '2027년 03월 14일 (일) 01시 ~ 04시 (3시간)',
    );
    expect(
      period(DateTime(2027, 11, 7), DateTime(2027, 11, 7, 4, 30)),
      '2027년 11월 07일 (일) 00시 ~ 04시 30분 (4시간 30분)',
    );
    expect(
      period(DateTime(2027, 3, 13, 22), DateTime(2027, 3, 14, 4)),
      '2027년 03월 13일 (토) 22시 ~ 2027년 03월 14일 (일) 04시 (6시간)',
    );
  });
}
