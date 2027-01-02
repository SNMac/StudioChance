import 'package:flutter_test/flutter_test.dart';

import 'package:studio_chance/presentation/commons/extensions/string_extension.dart';

void main() {
  group('toZwjSpan', () {
    String zwjTextOf(String text) => text.toZwjSpan().toPlainText();

    test('단어 안의 글자 사이에만 넣고 공백과 줄바꿈 옆에는 넣지 않는다', () {
      expect(
        zwjTextOf('예약을 삭제\n할까요'),
        '예\u200D약\u200D을 삭\u200D제\n할\u200D까\u200D요',
      );
    });

    test('빈 문자열은 그대로 둔다', () {
      expect(zwjTextOf(''), '');
    });

    test('여러 코드로 이루어진 이모지를 쪼개지 않는다', () {
      for (final emoji in ['😀', '👍🏽', '🇰🇷', '❤️', '👨‍👩‍👧']) {
        expect(zwjTextOf(emoji), emoji);
        expect(zwjTextOf('가$emoji나'), '가\u200D$emoji\u200D나');
      }
    });

    test('이모지를 그리는 조각도 나누지 않는다', () {
      final span = '예약 👨‍👩‍👧가족'.toZwjSpan();

      expect(
        span.children!.map((child) => child.toPlainText()),
        contains('약 👨‍👩‍👧'),
      );
    });

    test('나란히 있는 이모지를 다른 이모지로 합치지 않는다', () {
      expect(zwjTextOf('👩💻'), '👩💻');
    });

    test('기호에서 줄이 바뀌는 영문과 주소는 그대로 둔다', () {
      for (final text in [
        'co-working space',
        'https://example.com/reservation/detail',
        '[firebase_auth/network-request-failed]',
      ]) {
        expect(zwjTextOf(text), text);
      }
    });

    test('영문·숫자에 붙은 한글은 떨어지지 않게 한다', () {
      expect(zwjTextOf('Google(Firebase)로'), 'Google(Firebase)\u200D로');
      expect(zwjTextOf('3시간'), '3\u200D시\u200D간');
    });
  });

  test("toZwjSpan은 '주세요' 앞의 공백만 줄바꿈 없는 공백으로 바꾼다", () {
    String spacesOf(String text) =>
        text.toZwjSpan().toPlainText().replaceAll('\u200D', '');

    expect(
      spacesOf('잠시 후 다시 시도해 주세요.\n코드를 확인해 주세요'),
      '잠시 후 다시 시도해\u00A0주세요.\n코드를 확인해\u00A0주세요',
    );
    expect(spacesOf('[값] 주세요'), '[값] 주세요');
    expect(spacesOf('예약 주소를 확인합니다'), '예약 주소를 확인합니다');
  });

  group('withObjectParticle', () {
    test('받침이 있으면 을을 붙인다', () {
      expect('수원아주대점'.withObjectParticle(), '수원아주대점을');
    });

    test('받침이 없으면 를을 붙인다', () {
      expect('파티룸 하루'.withObjectParticle(), '파티룸 하루를');
    });

    test('끝 글자가 한글이 아니면 을(를)을 붙인다', () {
      expect('Studio 1'.withObjectParticle(), 'Studio 1을(를)');
    });
  });
}
