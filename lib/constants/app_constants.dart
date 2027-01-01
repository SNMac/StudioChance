import 'package:flutter/services.dart';

/// 화면에 표시하는 앱 이름. dev 앱을 prod와 구분한다
///
/// 홈 화면의 앱 이름은 Android `build.gradle.kts`의 `app_name`과 iOS `Custom-*.xcconfig`의
/// `APP_DISPLAY_NAME`에 같은 값으로 따로 있다
const String appName = appFlavor == 'dev'
    ? 'SpaceManager (Dev)'
    : 'SpaceManager';

/// 문의 메일을 받는 주소
const String supportEmail = 'space_manager@icloud.com';

/// 웹에 공개한 문서 (`public/`)
const String privacyPolicyUrl = 'https://space-manager.web.app/privacy';
const String termsUrl = 'https://space-manager.web.app/terms';
