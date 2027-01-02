import 'package:fpdart/fpdart.dart';

import 'package:studio_chance/domain/entities/push_message.dart';

abstract interface class NotificationRepository {
  /// 알림 권한 요청
  /// - 허용됨(authorized/provisional)이면 `true`
  Future<Either<Exception, bool>> requestPermission();

  /// 이 기기를 FCM에 등록한다.
  /// - 기기 ID(FID)는 [onRegistered]로 오므로 먼저 구독하고 호출한다
  Future<Either<Exception, void>> register();

  /// 이 기기가 등록될 때마다 FID를 보내는 스트림 (FID가 바뀌었을 때 포함)
  Stream<String> get onRegistered;

  /// 이 기기([fid])로 [uid]의 알림을 받도록 저장한다.
  /// - 같은 기기를 쓰던 다른 사용자의 알림은 더 이상 이 기기로 오지 않는다 (ADR-0008)
  Future<Either<Exception, void>> saveInstallation({
    required String uid,
    required String fid,
  });

  /// 이 기기의 등록을 지우고 FCM 등록을 해제한다 (로그아웃용)
  /// - 이번 실행에서 저장한 적이 없어도 지난 실행에서 저장한 등록을 지운다
  /// - 로그인된 동안에만 지울 수 있으므로 로그아웃보다 먼저 호출한다
  /// - 실패하거나 응답이 늦어도 예외 없이 끝난다. 로그아웃을 막지 않기 위해서다
  Future<void> unregister();

  /// 앱이 포그라운드일 때 수신한 메시지
  Stream<PushMessage> get foregroundMessages;

  /// 백그라운드에서 알림을 탭해 앱이 열린 경우의 메시지
  Stream<PushMessage> get openedAppMessages;

  /// 종료 상태에서 알림을 탭해 앱이 실행됐다면 그 메시지
  Future<PushMessage?> getInitialMessage();

  /// 로컬 알림 초기화 (Android 채널 생성 포함)
  ///
  /// [onTap]에는 탭한 알림의 메시지가 전달된다. 제목과 본문은 담기지 않는다.
  Future<Either<Exception, void>> initLocalNotifications({
    required void Function(PushMessage message) onTap,
  });

  /// iOS 포그라운드에서 시스템이 알림 배너를 직접 표시하도록 설정한다.
  ///
  /// 이 설정을 끄면 UNUserNotificationCenterDelegate가 presentationOptions=0을
  /// 반환해, 앱이 flutter_local_notifications로 만든 알림까지 함께 억제된다
  /// (배너 없이 알림 센터에만 쌓임). Android에는 해당 개념이 없다.
  Future<Either<Exception, void>> enableForegroundPresentation();

  /// 포그라운드 수신 메시지를 로컬 알림으로 표시한다.
  Future<Either<Exception, void>> showLocalNotification(PushMessage message);
}
