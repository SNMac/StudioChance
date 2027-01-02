import 'package:flutter_test/flutter_test.dart';

import 'package:studio_chance/data/models/reservation_ocr_result_model.dart';

void main() {
  DateTime? parse(String? value) =>
      ReservationOcrResultModel.fromJson({'startTime': value}).startTime;

  for (final value in [
    '2026-05-31T13:30:00',
    '2026-05-31T13:30:00Z',
    '2026-05-31T13:30:00.000Z',
    '2026-05-31T13:30:00+09:00',
    '2026-05-31T13:30:00-0500',
    '2026-05-31 13:30+09:00',
  ]) {
    test('$value의 시각을 시간대로 바꾸지 않고 그대로 읽는다', () {
      // DateTime의 ==는 isUtc까지 비교한다
      expect(parse(value), DateTime(2026, 5, 31, 13, 30));
    });
  }

  for (final value in [
    '2026-05-31T13:30:45',
    '2026-05-31T13:30:45.123456',
    '2026-05-31T13:30:45.123Z',
    '2026-05-31T13:30:45+09:00',
  ]) {
    test('$value의 초 이하를 버리고 분까지만 읽는다', () {
      expect(parse(value), DateTime(2026, 5, 31, 13, 30));
    });
  }

  test('날짜만 있으면 그날 00:00으로 읽는다', () {
    expect(parse('2026-05-31'), DateTime(2026, 5, 31));
  });

  test('읽을 수 없는 값은 null이다', () {
    expect(parse('오후 1시'), isNull);
    expect(parse(''), isNull);
    expect(parse(null), isNull);
  });
}
