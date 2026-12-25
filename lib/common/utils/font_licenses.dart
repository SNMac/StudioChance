import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 앱에 직접 넣은 폰트의 라이선스 원문. 폰트를 추가하면 여기에도 추가한다
const _fontLicenseAssets = {
  'Pretendard': 'assets/licenses/pretendard_ofl.txt',
  'GoogleSans': 'assets/licenses/googlesans_ofl.txt',
};

/// 폰트 라이선스를 오픈소스 라이선스 화면에 등록한다
///
/// Flutter는 패키지의 LICENSE 파일만 모으고 `assets/fonts`의 폰트는 알지 못한다.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: family, value: asset)
        in _fontLicenseAssets.entries) {
      yield LicenseEntryWithLineBreaks([
        family,
      ], await rootBundle.loadString(asset));
    }
  });
}
