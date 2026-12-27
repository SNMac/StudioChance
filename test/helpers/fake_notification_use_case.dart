import 'dart:async';

import 'package:fpdart/fpdart.dart';

import 'package:studio_chance/domain/entities/push_message.dart';
import 'package:studio_chance/domain/use_cases/notification_use_case.dart';

/// 호출을 기록하고 스트림 이벤트를 흉내낼 수 있는 [NotificationUseCase] fake.
///
/// 모든 메서드는 즉시 성공한다. 특정 메서드의 타이밍을 바꿔야 하는 테스트는
/// 상속해서 해당 메서드만 override한다.
class FakeNotificationUseCase implements NotificationUseCase {
  final _registeredController = StreamController<String>.broadcast();
  final _foregroundController = StreamController<PushMessage>.broadcast();
  final _openedAppController = StreamController<PushMessage>.broadcast();

  int requestPermissionCallCount = 0;
  int enableForegroundPresentationCallCount = 0;

  /// [register]가 돌려주는 이 기기의 FID
  static const deviceFid = 'device-fid';

  /// 저장한 기기 등록 (uid, fid)
  final List<(String uid, String fid)> savedInstallations = [];
  final List<PushMessage> shownLocalNotifications = [];

  /// SDK가 스스로 다시 등록한 상황(FID 변경 등)을 흉내낸다.
  /// 살아남은 구독이 어느 계정의 것인지 확인할 때 쓴다.
  void emitRegistered(String fid) => _registeredController.add(fid);

  void emitForegroundMessage(PushMessage message) =>
      _foregroundController.add(message);

  /// 알림을 눌러 앱을 연 상황을 흉내낸다
  void emitOpenedAppMessage(PushMessage message) =>
      _openedAppController.add(message);

  Future<void> dispose() async {
    await _registeredController.close();
    await _foregroundController.close();
    await _openedAppController.close();
  }

  @override
  Future<Either<Exception, bool>> requestPermission() async {
    requestPermissionCallCount++;
    return right(true);
  }

  @override
  Future<Either<Exception, void>> enableForegroundPresentation() async {
    enableForegroundPresentationCallCount++;
    return right(null);
  }

  /// 실제 SDK처럼 이미 등록된 기기여도 매번 FID를 스트림으로 보낸다.
  /// 듣는 구독이 없으면 그대로 사라진다.
  @override
  Future<Either<Exception, void>> register() async {
    emitRegistered(deviceFid);
    return right(null);
  }

  @override
  Stream<String> get onRegistered => _registeredController.stream;

  @override
  Future<Either<Exception, void>> saveInstallation({
    required String uid,
    required String fid,
  }) async {
    savedInstallations.add((uid, fid));
    return right(null);
  }

  @override
  Stream<PushMessage> get foregroundMessages => _foregroundController.stream;

  @override
  Stream<PushMessage> get openedAppMessages => _openedAppController.stream;

  @override
  Future<PushMessage?> getInitialMessage() async => null;

  @override
  Future<Either<Exception, void>> initLocalNotifications({
    required void Function(PushMessage message) onTap,
  }) async => right(null);

  @override
  Future<Either<Exception, void>> showLocalNotification(
    PushMessage message,
  ) async {
    shownLocalNotifications.add(message);
    return right(null);
  }
}
