import 'package:flutter_test/flutter_test.dart';

import 'package:studio_chance/presentation/commons/extensions/string_extension.dart';

void main() {
  group('insertZwj', () {
    test('단어 안의 글자 사이에만 넣고 공백과 줄바꿈 옆에는 넣지 않는다', () {
      expect(
        '예약을 삭제\n할까요'.insertZwj(),
        '예\u200D약\u200D을 삭\u200D제\n할\u200D까\u200D요',
      );
    });

    test('빈 문자열은 그대로 둔다', () {
      expect(''.insertZwj(), '');
    });

    test('여러 코드로 이루어진 이모지를 쪼개지 않는다', () {
      for (final emoji in ['😀', '👍🏽', '🇰🇷', '❤️', '👨‍👩‍👧']) {
        expect(emoji.insertZwj(), emoji);
        expect('가$emoji나'.insertZwj(), '가\u200D$emoji\u200D나');
      }
    });

    test('나란히 있는 이모지를 다른 이모지로 합치지 않는다', () {
      expect('👩💻'.insertZwj(), '👩💻');
    });

    test('기호에서 줄이 바뀌는 영문과 주소는 그대로 둔다', () {
      for (final text in [
        'co-working space',
        'https://example.com/reservation/detail',
        '[firebase_auth/network-request-failed]',
      ]) {
        expect(text.insertZwj(), text);
      }
    });

    test('영문·숫자에 붙은 한글은 떨어지지 않게 한다', () {
      expect('Google(Firebase)로'.insertZwj(), 'Google(Firebase)\u200D로');
      expect('3시간'.insertZwj(), '3\u200D시\u200D간');
    });
  });

  group('toZwjSpan', () {
    test('insertZwj와 같은 글을 만들고 이모지를 조각으로 나누지 않는다', () {
      const text = '예약 👨‍👩‍👧가족 3시간';
      final span = text.toZwjSpan();

      expect(span.toPlainText(), text.insertZwj());
      expect(
        span.children!.map((child) => child.toPlainText()),
        contains('약 👨‍👩‍👧'),
      );
    });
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
