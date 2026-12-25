import 'package:flutter_test/flutter_test.dart';

import 'package:studio_chance/presentation/commons/extensions/price_formatter.dart';

void main() {
  test('짧은 금액은 만·억 단위로 줄이고 나머지를 버린다', () {
    expect(0.compactAmount, '0');
    expect(9000.compactAmount, '9,000');
    expect(3450000.compactAmount, '345만');
    expect(19809999.compactAmount, '1,980만');
    expect(99999999.compactAmount, '9,999만');
    expect(100000000.compactAmount, '1억');
    expect(129999999.compactAmount, '1.2억');
  });
}
