import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_chance/common/utils/font_licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('pubspec에 넣은 폰트는 모두 라이선스를 등록한다', () async {
    LicenseRegistry.reset();
    addTearDown(LicenseRegistry.reset);
    registerFontLicenses();

    final registered = await LicenseRegistry.licenses
        .expand((entry) => entry.packages)
        .toSet();
    final families = RegExp(r'- family: (\S+)')
        .allMatches(File('pubspec.yaml').readAsStringSync())
        .map((match) => match.group(1)!)
        .toSet();

    expect(families, isNotEmpty);
    expect(registered, containsAll(families));
  });
}
