import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:logger/logger.dart';

import 'package:studio_chance/bootstrap.dart';
import 'package:studio_chance/data/data_sources/remote_config.dart';

import 'firebase_options_dev.dart';

void main() => bootstrap(
  firebaseOptions: DefaultFirebaseOptions.currentPlatform,
  configureFlavor: () async {
    // dev 플레이버는 항상 디버그 AppCheck Provider 사용
    await FirebaseAppCheck.instance.activate(
      providerAndroid: AndroidDebugProvider(),
      providerApple: AppleDebugProvider(),
    );
    unawaited(_warnIfAppCheckTokenUnavailable());

    // 모델 변경을 확인하기 쉽도록 prod(24시간)보다 짧게 둔다
    await initializeRemoteConfig(
      minimumFetchInterval: const Duration(minutes: 5),
    );
  },
);

/// 디버그 토큰이 등록되지 않은 기기에서는 OCR·초대 코드가 실패하고 나서야 원인이 드러난다.
/// 네이티브 SDK의 실패 로그는 `flutter run` 출력에 나오지 않으므로 시작할 때 토큰을 받아 보고 알린다
Future<void> _warnIfAppCheckTokenUnavailable() async {
  const guide =
      '이 기기의 App Check 디버그 토큰이 등록되지 않았을 수 있다 '
      '→ docs/operations.md "App Check 디버그 토큰 등록"';
  try {
    final token = await FirebaseAppCheck.instance.getToken();
    if (token == null) Logger().w('App Check 토큰이 비어 있다. $guide');
  } catch (e) {
    Logger().w('App Check 토큰을 받지 못했다. $guide', error: e);
  }
}
