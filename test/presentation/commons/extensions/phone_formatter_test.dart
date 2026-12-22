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
}
