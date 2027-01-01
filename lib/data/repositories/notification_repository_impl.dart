import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:fpdart/fpdart.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/exceptions/notification_exceptions.dart';
import 'package:studio_chance/common/utils/exception_utils.dart';
import 'package:studio_chance/data/data_sources/local_notification_data_source.dart';
import 'package:studio_chance/data/data_sources/non_fatal_error_recorder.dart';
import 'package:studio_chance/data/data_sources/notification_data_source.dart';
import 'package:studio_chance/data/data_sources/offline_checker.dart';
import 'package:studio_chance/data/data_sources/user_data_source.dart';
import 'package:studio_chance/data/models/push_message_mapper.dart';
import 'package:studio_chance/domain/entities/push_message.dart';
import 'package:studio_chance/domain/repository_interfaces/notification_repository.dart';

part 'notification_repository_impl.g.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  /// [unregister]의 각 단계를 기다리는 최대 시간.
  /// 오프라인이면 Firestore 쓰기의 Future가 다시 연결될 때까지 끝나지 않는다
  static const _unregisterStepTimeout = Duration(seconds: 5);

  final Logger _logger = Logger();

  final NotificationDataSource _notificationDataSource;
  final LocalNotificationDataSource _localNotificationDataSource;
  final UserDataSource _userDataSource;
  final OfflineChecker _isOffline;
  final NonFatalErrorRecorder _recordNonFatalError;

  /// 이번 실행에서 마지막으로 등록한 이 기기의 FID. 로그아웃할 때 지울 문서를 찾는 데 쓴다
  String? _lastFid;

  NotificationRepositoryImpl({
    required this._notificationDataSource,
    required this._localNotificationDataSource,
    required this._userDataSource,
    this._isOffline = isDeviceOffline,
    this._recordNonFatalError = recordNonFatalErrorToCrashlytics,
  });

  @override
  Future<Either<Exception, bool>> requestPermission() async {
    try {
      final settings = await _notificationDataSource.requestPermission();
      final granted =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;

      _logger.i('알림 권한 요청 결과: ${settings.authorizationStatus}');
      return right(granted);
    } catch (e, stackTrace) {
      _logger.e('알림 권한 요청 실패', error: e, stackTrace: stackTrace);
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, void>> enableForegroundPresentation() async {
    try {
      await _notificationDataSource.enableForegroundPresentation();
      return right(null);
    } catch (e, stackTrace) {
      _logger.e('포그라운드 알림 표시 설정 실패', error: e, stackTrace: stackTrace);
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, void>> register() async {
    try {
      await _notificationDataSource.register();
      return right(null);
    } catch (e, stackTrace) {
      _logger.e('FCM 등록 실패', error: e, stackTrace: stackTrace);
      unawaited(_recordRegisterFailure(e, stackTrace));
      return left(toException(e));
    }
  }

  /// 화면에 알리지 않는 실패라, 남기지 않으면 알림이 오지 않는 것을 아무도 모른다
  Future<void> _recordRegisterFailure(Object e, StackTrace stackTrace) async {
    if (e is NotificationNetworkException ||
        e is NotificationPermissionDeniedException ||
        await _isOffline()) {
      return;
    }
    // Android는 코드를 항상 unknown으로 알려 메시지까지 있어야 원인을 알 수 있다
    await _recordNonFatalError.tryRecord(e, stackTrace, 'FCM 등록 실패');
  }

  @override
  Stream<String> get onRegistered => _notificationDataSource.onRegistered;

  @override
  Future<Either<Exception, void>> saveInstallation({
    required String uid,
    required String fid,
  }) async {
    _lastFid = fid;
    try {
      await _userDataSource.saveFcmInstallation(fid, uid: uid);

      // 기기 확인 때 Firestore의 기기 등록 중 이 기기 것을 고르도록 앞부분을 남긴다 (디버그 빌드에서만 출력)
      final fidHead = fid.length > 8 ? fid.substring(0, 8) : fid;
      _logger.i('기기 등록 완료\nuid: $uid\nFID 앞부분: $fidHead');
      return right(null);
    } catch (e, stackTrace) {
      _logger.e('기기 등록 실패', error: e, stackTrace: stackTrace);
      return left(toException(e));
    }
  }

  @override
  Future<void> unregister() async {
    final fid = _lastFid ?? await _findInstallationId();
    if (fid == null) return;
    _lastFid = null;

    // 알림을 멈추는 것은 문서 삭제다. FCM 등록 해제만으로는 앱을 다시 켤 때까지만 멈춘다.
    // SDK가 같은 FID로 스스로 다시 등록하기 때문이다 (ADR-0008)
    try {
      await _userDataSource
          .deleteFcmInstallation(fid)
          .timeout(_unregisterStepTimeout);
      _logger.i('기기 등록 삭제 완료 (로그아웃)');
    } on TimeoutException {
      // 오프라인이면 등록 해제도 실패하는데, SDK가 뒤에서 계속 재시도하면서
      // 다음에 로그인한 계정의 등록을 미루거나 풀어 버리므로 부르지 않는다
      _logger.w('기기 등록 삭제 시간 초과 (무시)');
      return;
    } catch (e) {
      _logger.w('기기 등록 삭제 실패 (무시)', error: e);
    }

    try {
      await _notificationDataSource.unregister().timeout(
        _unregisterStepTimeout,
      );
    } catch (e) {
      _logger.w('FCM 등록 해제 실패 (무시)', error: e);
    }
  }

  /// 이번 실행에서 등록하지 못했어도 지난 실행에서 만든 문서가 남아 있을 수 있어 FID를 직접 구한다
  Future<String?> _findInstallationId() async {
    try {
      return await _notificationDataSource.getInstallationId().timeout(
        _unregisterStepTimeout,
      );
    } catch (e, stackTrace) {
      _logger.w('FID 조회 실패 (무시)', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  @override
  Stream<PushMessage> get foregroundMessages =>
      _notificationDataSource.onMessage.map((message) => message.toEntity());

  @override
  Stream<PushMessage> get openedAppMessages => _notificationDataSource
      .onMessageOpenedApp
      .map((message) => message.toEntity());

  @override
  Future<PushMessage?> getInitialMessage() async {
    final message = await _notificationDataSource.getInitialMessage();
    return message?.toEntity();
  }

  @override
  Future<Either<Exception, void>> initLocalNotifications({
    required void Function(PushMessage message) onTap,
  }) async {
    try {
      await _localNotificationDataSource.initialize(
        onTap: (payload) {
          final message = _messageFromPayload(payload);
          if (message != null) onTap(message);
        },
      );
      return right(null);
    } catch (e, stackTrace) {
      _logger.e('로컬 알림 초기화 실패', error: e, stackTrace: stackTrace);
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, void>> showLocalNotification(
    PushMessage message,
  ) async {
    try {
      await _localNotificationDataSource.show(
        title: message.title ?? '알림',
        body: message.body ?? '',
        payload: jsonEncode(message.data),
      );
      return right(null);
    } catch (e, stackTrace) {
      _logger.e('로컬 알림 표시 실패', error: e, stackTrace: stackTrace);
      return left(toException(e));
    }
  }

  /// [showLocalNotification]이 `jsonEncode`한 payload를 메시지로 되돌린다.
  PushMessage? _messageFromPayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;

    try {
      return pushMessageFromData(jsonDecode(payload) as Map<String, dynamic>);
    } catch (e) {
      _logger.w('알림 payload 파싱 실패', error: e);
      return null;
    }
  }
}

@Riverpod(keepAlive: true)
NotificationRepository notificationRepository(Ref ref) {
  return NotificationRepositoryImpl(
    notificationDataSource: ref.watch(notificationDataSourceProvider),
    localNotificationDataSource: ref.watch(localNotificationDataSourceProvider),
    userDataSource: ref.watch(userDataSourceProvider),
  );
}
