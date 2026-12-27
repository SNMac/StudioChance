import 'dart:async';
import 'dart:io';

/// 기기가 인터넷에 연결되지 않았는지 확인한다 (테스트에서 바꿔 끼우기 위해 주입)
typedef OfflineChecker = Future<bool> Function();

/// 서버 주소를 찾을 수 있는지로 판단한다.
///
/// App Check와 FCM, iOS의 Callable은 연결이 끊겨도 코드를 `unknown`으로만 알려, 오류만 보고는
/// 설정이 잘못된 것과 구분할 수 없다. 메시지는 플랫폼과 기기 언어마다 달라 쓰지 않는다
Future<bool> isDeviceOffline() async {
  try {
    await InternetAddress.lookup('firestore.googleapis.com')
        .timeout(const Duration(seconds: 3));
    return false;
  } on SocketException {
    return true;
  } on TimeoutException {
    return true;
  }
}
