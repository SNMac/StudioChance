import 'package:fpdart/fpdart.dart';

import 'package:studio_chance/domain/entities/push_message.dart';
import 'package:studio_chance/domain/repository_interfaces/notification_repository.dart';

abstract interface class NotificationUseCase {
  Future<Either<Exception, bool>> requestPermission();

  /// 이 기기를 FCM에 등록한다. FID는 [onRegistered]로 오므로 먼저 구독하고 호출한다.
  Future<Either<Exception, void>> register();

  Stream<String> get onRegistered;

  /// 이 기기([fid])로 [uid]의 알림을 받도록 저장한다.
  Future<Either<Exception, void>> saveInstallation({
    required String uid,
    required String fid,
  });

  Stream<PushMessage> get foregroundMessages;

  Stream<PushMessage> get openedAppMessages;

  Future<PushMessage?> getInitialMessage();

  Future<Either<Exception, void>> initLocalNotifications({
    required void Function(PushMessage message) onTap,
  });

  /// iOS 포그라운드에서 시스템이 알림 배너를 직접 표시하도록 설정한다.
  Future<Either<Exception, void>> enableForegroundPresentation();

  Future<Either<Exception, void>> showLocalNotification(PushMessage message);
}

/// 현재는 모든 메서드가 Repository로 단순 위임한다.
/// Presentation이 Repository를 직접 호출하지 않도록 계층을 유지하기 위함이며,
/// 알림 정책(예: 방해 금지 시간)이 생기면 이 계층에 추가한다. (D10)
class NotificationUseCaseImpl implements NotificationUseCase {
  final NotificationRepository _notificationRepository;

  NotificationUseCaseImpl({required this._notificationRepository});

  @override
  Future<Either<Exception, bool>> requestPermission() =>
      _notificationRepository.requestPermission();

  @override
  Future<Either<Exception, void>> register() =>
      _notificationRepository.register();

  @override
  Stream<String> get onRegistered => _notificationRepository.onRegistered;

  @override
  Future<Either<Exception, void>> saveInstallation({
    required String uid,
    required String fid,
  }) => _notificationRepository.saveInstallation(uid: uid, fid: fid);

  @override
  Stream<PushMessage> get foregroundMessages =>
      _notificationRepository.foregroundMessages;

  @override
  Stream<PushMessage> get openedAppMessages =>
      _notificationRepository.openedAppMessages;

  @override
  Future<PushMessage?> getInitialMessage() =>
      _notificationRepository.getInitialMessage();

  @override
  Future<Either<Exception, void>> initLocalNotifications({
    required void Function(PushMessage message) onTap,
  }) => _notificationRepository.initLocalNotifications(onTap: onTap);

  @override
  Future<Either<Exception, void>> enableForegroundPresentation() =>
      _notificationRepository.enableForegroundPresentation();

  @override
  Future<Either<Exception, void>> showLocalNotification(PushMessage message) =>
      _notificationRepository.showLocalNotification(message);
}
