import 'package:flutter_test/flutter_test.dart';

import 'package:studio_chance/presentation/commons/extensions/phone_formatter.dart';

void main() {
  test('가운데 자리를 가리고 앞자리와 뒤 네 자리만 남긴다', () {
    expect('01012345678'.maskedPhone, '010-****-5678');
    expect('010-123-4567'.maskedPhone, '010-****-4567');
  });

  test('형식에 맞지 않는 번호는 뒷자리를 드러내지 않는다', () {
    expect('0101234'.maskedPhone, '010-****');
    expect('010'.maskedPhone, '****');
    expect(''.maskedPhone, '****');
  });

  test('안심번호는 국번 네 자리를 남기고 가운데를 가린다', () {
    expect('050712345678'.maskedPhone, '0507-****-5678');
  });

  test('서울 지역번호(02)는 앞 두 자리를 국번으로 나누고 가운데를 가린다', () {
    expect('0212345678'.formattedPhone, '02-1234-5678');
    expect('021234567'.formattedPhone, '02-123-4567');
    expect('021'.formattedPhone, '02-1');
    expect('02'.formattedPhone, '02');
    expect('0212345678'.maskedPhone, '02-****-5678');
  });

  test('안심번호는 앞 네 자리를, 그 밖의 번호는 앞 세 자리를 국번으로 나눈다', () {
    expect('050712345678'.formattedPhone, '0507-1234-5678');
    expect('05071234567'.formattedPhone, '0507-123-4567');
    expect('05071'.formattedPhone, '0507-1');
    expect('0507'.formattedPhone, '0507');
    expect('01012345678'.formattedPhone, '010-1234-5678');
    expect('0101234567'.formattedPhone, '010-123-4567');
    expect('0101'.formattedPhone, '010-1');
  });

  group('입력 포매터', () {
    /// 숫자를 하나씩 입력한 결과
    String type(String digits) {
      var value = TextEditingValue.empty;
      for (final digit in digits.split('')) {
        value = PhoneNumberInputFormatter().formatEditUpdate(
          value,
          TextEditingValue(text: '${value.text}$digit'),
        );
      }
      return value.text;
    }

    test('안심번호는 12자리까지 받는다', () {
      expect(type('050712345678'), '0507-1234-5678');
      expect(type('0507123456789'), '0507-1234-5678');
    });

    test('서울 지역번호는 앞 두 자리를 국번으로 나눈다', () {
      expect(type('021234567'), '02-123-4567');
      expect(type('0212345678'), '02-1234-5678');
    });

    test('그 밖의 번호는 11자리까지 받는다', () {
      expect(type('01012345678'), '010-1234-5678');
      expect(type('010123456789'), '010-1234-5678');
    });
  });
}
