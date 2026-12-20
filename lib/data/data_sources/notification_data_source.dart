import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/exceptions/notification_exceptions.dart';

part 'notification_data_source.g.dart';

abstract interface class NotificationDataSource {
  /// 토큰이 갱신되는 것을 감지하는 스트림
  Stream<String> get onTokenRefresh;

  /// 알림 권한 요청
  Future<NotificationSettings> requestPermission();

  /// iOS 포그라운드에서 시스템이 알림 배너를 직접 표시하도록 설정한다.
  Future<void> enableForegroundPresentation();

  /// 현재 기기의 FCM 토큰 가져오기
  Future<String> getFcmToken();

  /// 로그아웃 시 SDK 캐시 정리
  Future<void> deleteToken();

  /// 앱이 포그라운드일 때 수신한 메시지 스트림
  Stream<RemoteMessage> get onMessage;

  /// 앱이 백그라운드일 때 알림을 탭해 앱이 열린 경우의 메시지 스트림
  Stream<RemoteMessage> get onMessageOpenedApp;

  /// 앱이 종료된 상태에서 알림을 탭해 실행됐다면 그 메시지 (아니면 null)
  Future<RemoteMessage?> getInitialMessage();
}

class FirebaseMessagingDataSource implements NotificationDataSource {
  final Logger _logger = Logger();
  final FirebaseMessaging _messaging;

  FirebaseMessagingDataSource(this._messaging);

  @override
  // firebase_messaging 17에서 deprecated. FID로 전환하며 바꾼다 (#50)
  // ignore: deprecated_member_use
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  @override
  Future<NotificationSettings> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    _logger.d('알림 권한 상태: ${settings.authorizationStatus}');
    return settings;
  }

  @override
  Future<String> getFcmToken() async {
    try {
      // firebase_messaging 17에서 deprecated. FID로 전환하며 바꾼다 (#50)
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      if (token == null) {
        throw NotificationPlatformException(message: 'FCM Token이 null입니다.');
      }
      return token;
    } catch (e) {
      throw _handleNotificationError(e);
    }
  }

  @override
  Future<void> deleteToken() async {
    try {
      // firebase_messaging 17에서 deprecated. FID로 전환하며 바꾼다 (#50)
      // ignore: deprecated_member_use
      await _messaging.deleteToken();
    } catch (e) {
      _logger.w('FCM 토큰 삭제 실패', error: e);
    }
  }

  @override
  Future<void> enableForegroundPresentation() =>
      _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

  @override
  Stream<RemoteMessage> get onMessage => FirebaseMessaging.onMessage;

  @override
  Stream<RemoteMessage> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp;

  @override
  Future<RemoteMessage?> getInitialMessage() => _messaging.getInitialMessage();

  // ===========================================================================
  // Error Handling
  // ===========================================================================

  Exception _handleNotificationError(Object e) {
    _logger.e('Notification Error', error: e);

    if (e is NotificationException) return e;

    if (e is FirebaseException) {
      final msg = e.message ?? 'Firebase Messaging Error';
      final code = e.code;

      switch (code) {
        // 1. 권한 관련
        case 'permission-blocked':
        case 'notifications-blocked':
          return NotificationPermissionDeniedException(
            message: msg,
            code: code,
          );

        // 2. 플랫폼/환경 문제
        case 'failed-precondition':
        case 'missing-dependencies':
        case 'operation-not-allowed':
          return NotificationPlatformException(message: msg, code: code);

        // 3. 설정 에러
        case 'no-app':
        case 'invalid-options':
          return NotificationConfigException(message: msg, code: code);

        // 4. 네트워크 및 요청 제한
        case 'network-request-failed':
        case 'unavailable':
          return NotificationNetworkException(message: msg, code: code);
        case 'too-many-requests':
          return NotificationTooManyRequestsException(message: msg, code: code);

        default:
          return NotificationUnknownException(message: msg, code: code);
      }
    }

    return NotificationUnknownException(message: e.toString());
  }
}

@Riverpod(keepAlive: true)
NotificationDataSource notificationDataSource(Ref ref) {
  return FirebaseMessagingDataSource(FirebaseMessaging.instance);
}
