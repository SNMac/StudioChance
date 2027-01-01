import 'package:firebase_app_installations/firebase_app_installations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/exceptions/notification_exceptions.dart';

part 'notification_data_source.g.dart';

abstract interface class NotificationDataSource {
  /// 이 기기가 FCM에 등록될 때마다 FID(Firebase Installation ID)를 보내는 스트림.
  /// [register]가 끝났을 때와 FID가 바뀌어 SDK가 스스로 다시 등록했을 때 온다
  Stream<String> get onRegistered;

  /// 이 기기의 FID. [onRegistered]가 보내는 값과 같고, FCM에 등록하지 않았어도 구할 수 있다
  Future<String> getInstallationId();

  /// 알림 권한 요청
  Future<NotificationSettings> requestPermission();

  /// iOS 포그라운드에서 시스템이 알림 배너를 직접 표시하도록 설정한다.
  Future<void> enableForegroundPresentation();

  /// 이 기기를 FCM에 등록한다. FID는 반환하지 않고 [onRegistered]로 보낸다
  /// - 이미 등록된 기기여도 매번 다시 보낸다
  /// - AndroidManifest·Info.plist에서 FID 등록을 켜 두지 않으면 실패한다
  Future<void> register();

  /// 이 기기의 FCM 등록을 해제한다
  /// - FID 자체는 그대로라, 앱을 다시 켜면 SDK가 같은 FID로 스스로 다시 등록한다
  Future<void> unregister();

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
  final FirebaseInstallations _installations;

  FirebaseMessagingDataSource(this._messaging, this._installations);

  @override
  Stream<String> get onRegistered => _messaging.onRegistered;

  @override
  Future<String> getInstallationId() => _installations.getId();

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
  Future<void> register() async {
    try {
      await _messaging.register();
    } catch (e) {
      throw _handleNotificationError(e);
    }
  }

  @override
  Future<void> unregister() async {
    try {
      await _messaging.unregister();
    } catch (e) {
      throw _handleNotificationError(e);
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
  return FirebaseMessagingDataSource(
    FirebaseMessaging.instance,
    FirebaseInstallations.instance,
  );
}
