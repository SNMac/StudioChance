import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/common/exceptions/notification_exceptions.dart';
import 'package:studio_chance/data/repositories/notification_repository_impl.dart';
import 'package:studio_chance/domain/entities/push_message.dart';

import '../../helpers/either_expectations.dart';
import '../../helpers/mocks.dart';

void main() {
  late MockLocalNotificationDataSource localNotifications;
  late NotificationRepositoryImpl repository;
  late List<PushMessage> tapped;

  /// 기기에 뜬 알림을 탭한 것처럼 payload를 돌려준다
  late void Function(String? payload) tapNotification;

  setUp(() async {
    localNotifications = MockLocalNotificationDataSource();
    repository = NotificationRepositoryImpl(
      notificationDataSource: MockNotificationDataSource(),
      localNotificationDataSource: localNotifications,
      userDataSource: MockUserDataSource(),
    );
    tapped = [];

    when(() => localNotifications.initialize(onTap: any(named: 'onTap')))
        .thenAnswer((invocation) async {
          tapNotification =
              invocation.namedArguments[#onTap] as void Function(String?);
        });
    expectRight(await repository.initLocalNotifications(onTap: tapped.add));
  });

  test('표시한 로컬 알림을 탭하면 그 메시지의 종류와 데이터를 전달한다', () async {
    String? payload;
    when(
      () => localNotifications.show(
        title: any(named: 'title'),
        body: any(named: 'body'),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((invocation) async {
      payload = invocation.namedArguments[#payload] as String?;
    });
    const data = {'type': 'joinRequest', 'storeId': 'store1'};
    expectRight(
      await repository.showLocalNotification(
        const PushMessage(type: 'joinRequest', title: '가입 신청', data: data),
      ),
    );

    tapNotification(payload);

    expect(tapped, [const PushMessage(type: 'joinRequest', data: data)]);
  });

  test('payload가 없거나 읽을 수 없으면 전달하지 않는다', () {
    for (final payload in [null, '', '{', '[]']) {
      tapNotification(payload);
    }

    expect(tapped, isEmpty);
  });

  group('기기 등록 실패', () {
    Future<List<Object>> recordedAfterFailing(
      Exception error, {
      bool isOffline = false,
    }) async {
      final notifications = MockNotificationDataSource();
      final recorded = <Object>[];
      when(notifications.register).thenThrow(error);
      final result = await NotificationRepositoryImpl(
        notificationDataSource: notifications,
        localNotificationDataSource: localNotifications,
        userDataSource: MockUserDataSource(),
        isOffline: () async => isOffline,
        recordNonFatalError: (error, _, _) async => recorded.add(error),
      ).register();
      await pumpEventQueue();

      expect(expectLeft(result), same(error));
      return recorded;
    }

    // 화면에 알리지 않으므로 남기지 않으면 알림이 오지 않는 이유를 알 수 없다
    test('Crashlytics에 남긴다', () async {
      final error = NotificationUnknownException(
        message: 'FIS_AUTH_ERROR',
        code: 'unknown',
      );

      expect(await recordedAfterFailing(error), [same(error)]);
    });

    // Android는 연결이 끊겨도 코드를 unknown으로 알린다
    test('연결이 끊겼거나 알림을 허용하지 않았으면 남기지 않는다', () async {
      final unknown = NotificationUnknownException(
        message: '',
        code: 'unknown',
      );

      expect(await recordedAfterFailing(unknown, isOffline: true), isEmpty);
      expect(
        await recordedAfterFailing(NotificationNetworkException(message: '')),
        isEmpty,
      );
      expect(
        await recordedAfterFailing(
          NotificationPermissionDeniedException(message: ''),
        ),
        isEmpty,
      );
    });
  });

  group('이번 실행에서 등록하지 못한 기기의 등록 해제', () {
    late MockNotificationDataSource notifications;
    late MockUserDataSource users;
    late NotificationRepositoryImpl repository;

    setUp(() {
      notifications = MockNotificationDataSource();
      users = MockUserDataSource();
      repository = NotificationRepositoryImpl(
        notificationDataSource: notifications,
        localNotificationDataSource: localNotifications,
        userDataSource: users,
      );
      when(notifications.getInstallationId).thenAnswer((_) async => 'fid');
      when(notifications.unregister).thenAnswer((_) async {});
      when(() => users.deleteFcmInstallation(any())).thenAnswer((_) async {});
    });

    test('지난 실행에서 저장한 이 기기의 등록을 지우고 FCM 등록을 해제한다', () async {
      await repository.unregister();

      verifyInOrder([
        () => users.deleteFcmInstallation('fid'),
        notifications.unregister,
      ]);
    });

    test('FID를 구하지 못하면 아무것도 지우지 않고 끝난다', () async {
      when(notifications.getInstallationId).thenThrow(Exception('FID 조회 실패'));

      await repository.unregister();

      verifyNever(() => users.deleteFcmInstallation(any()));
      verifyNever(notifications.unregister);
    });

    // 시간을 앞당기려고 testWidgets를 쓴다
    testWidgets('FID를 구하는 일이 끝나지 않아도 끝난다', (tester) async {
      when(notifications.getInstallationId)
          .thenAnswer((_) => Completer<String>().future);
      var isDone = false;

      unawaited(repository.unregister().then((_) => isDone = true));
      await tester.pump(const Duration(seconds: 30));

      expect(isDone, isTrue);
      verifyNever(() => users.deleteFcmInstallation(any()));
    });
  });
}
