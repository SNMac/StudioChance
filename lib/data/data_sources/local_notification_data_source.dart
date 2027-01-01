import 'dart:math';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/exceptions/notification_exceptions.dart';
import 'package:studio_chance/constants/notification_constants.dart';

part 'local_notification_data_source.g.dart';

abstract interface class LocalNotificationDataSource {
  /// 플러그인 초기화 및 Android 알림 채널 생성
  ///
  /// [onTap]에는 알림 탭 시 payload 문자열이 전달된다. 종료된 앱이 알림 탭으로 켜졌으면
  /// 그 알림의 payload도 처음 한 번 전달된다.
  Future<void> initialize({required void Function(String? payload) onTap});

  /// 즉시 알림 표시 (포그라운드 수신 시 사용)
  Future<void> show({
    required String title,
    required String body,
    String? payload,
  });
}

class FlutterLocalNotificationDataSource
    implements LocalNotificationDataSource {
  final Logger _logger = Logger();
  final FlutterLocalNotificationsPlugin _plugin;

  /// 알림마다 다른 ID를 부여해 이전 알림을 덮어쓰지 않도록 한다.
  ///
  /// 0에서 시작하면 앱을 다시 켰을 때 알림창에 남은 이전 실행의 알림을 덮어쓴다.
  /// Android의 알림 ID는 32비트 정수라 시작 값을 그 절반 아래로 잡는다
  int _nextNotificationId = Random().nextInt(1 << 30);

  /// 로그인할 때마다 [initialize]가 다시 불려도 앱을 켠 알림은 한 번만 전달한다
  bool _isLaunchNotificationHandled = false;

  FlutterLocalNotificationDataSource(this._plugin);

  @override
  Future<void> initialize({
    required void Function(String? payload) onTap,
  }) async {
    try {
      const androidSettings = AndroidInitializationSettings(
        notificationIconName,
      );

      // 권한 요청은 firebase_messaging의 requestPermission()이 담당하므로
      // 여기서는 중복 요청하지 않는다.
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidSettings,
          iOS: darwinSettings,
        ),
        onDidReceiveNotificationResponse: (response) => onTap(response.payload),
      );

      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              notificationChannelId,
              notificationChannelName,
              description: notificationChannelDescription,
              importance: Importance.high,
            ),
          );
    } catch (e, stackTrace) {
      _logger.e('로컬 알림 초기화 실패', error: e, stackTrace: stackTrace);
      throw NotificationConfigException(message: e.toString());
    }

    await _deliverLaunchNotification(onTap);
  }

  /// 종료된 앱을 알림 탭으로 켜면 플러그인이 탭 콜백을 부르지 않으므로 직접 확인해 전달한다
  Future<void> _deliverLaunchNotification(
    void Function(String? payload) onTap,
  ) async {
    if (_isLaunchNotificationHandled) return;
    _isLaunchNotificationHandled = true;

    final NotificationAppLaunchDetails? details;
    try {
      details = await _plugin.getNotificationAppLaunchDetails();
    } catch (e, stackTrace) {
      _logger.w('앱을 켠 알림 확인 실패 (무시)', error: e, stackTrace: stackTrace);
      return;
    }
    if (details == null || !details.didNotificationLaunchApp) return;
    onTap(details.notificationResponse?.payload);
  }

  @override
  Future<void> show({
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      await _plugin.show(
        id: _nextNotificationId++,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            notificationChannelId,
            notificationChannelName,
            channelDescription: notificationChannelDescription,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        payload: payload,
      );
    } catch (e, stackTrace) {
      _logger.e('로컬 알림 표시 실패', error: e, stackTrace: stackTrace);
      throw NotificationUnknownException(message: e.toString());
    }
  }
}

@Riverpod(keepAlive: true)
LocalNotificationDataSource localNotificationDataSource(Ref ref) {
  return FlutterLocalNotificationDataSource(FlutterLocalNotificationsPlugin());
}
