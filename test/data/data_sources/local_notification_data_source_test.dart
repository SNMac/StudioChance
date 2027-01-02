import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/data/data_sources/local_notification_data_source.dart';

import '../../helpers/mocks.dart';

void main() {
  late MockFlutterLocalNotificationsPlugin plugin;
  late FlutterLocalNotificationDataSource dataSource;

  setUpAll(() => registerFallbackValue(const InitializationSettings()));

  setUp(() {
    plugin = MockFlutterLocalNotificationsPlugin();
    dataSource = FlutterLocalNotificationDataSource(plugin);
    when(
      () => plugin.initialize(
        settings: any(named: 'settings'),
        onDidReceiveNotificationResponse: any(
          named: 'onDidReceiveNotificationResponse',
        ),
      ),
    ).thenAnswer((_) async => true);
  });

  group('앱을 켠 알림', () {
    late List<String?> tapped;

    setUp(() => tapped = []);

    void stubLaunchDetails({required bool didNotificationLaunchApp}) =>
        when(plugin.getNotificationAppLaunchDetails).thenAnswer(
          (_) async => NotificationAppLaunchDetails(
            didNotificationLaunchApp,
            notificationResponse: const NotificationResponse(
              notificationResponseType:
                  NotificationResponseType.selectedNotification,
              payload: 'payload',
            ),
          ),
        );

    test('로그인할 때마다 초기화해도 payload를 한 번만 전달한다', () async {
      stubLaunchDetails(didNotificationLaunchApp: true);

      await dataSource.initialize(onTap: tapped.add);
      expect(tapped, ['payload']);

      await dataSource.initialize(onTap: tapped.add);
      expect(tapped, ['payload']);
    });

    test('알림으로 켠 것이 아니면 전달하지 않는다', () async {
      stubLaunchDetails(didNotificationLaunchApp: false);

      await dataSource.initialize(onTap: tapped.add);

      expect(tapped, isEmpty);
    });

    test('확인하지 못해도 초기화는 끝난다', () async {
      when(plugin.getNotificationAppLaunchDetails)
          .thenThrow(Exception('확인 실패'));

      await dataSource.initialize(onTap: tapped.add);

      expect(tapped, isEmpty);
    });
  });

  test('앱을 다시 켠 뒤 표시한 알림도 이전 알림과 ID가 겹치지 않는다', () async {
    final shownIds = <int>[];
    when(
      () => plugin.show(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        notificationDetails: any(named: 'notificationDetails'),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((invocation) async {
      shownIds.add(invocation.namedArguments[#id] as int);
    });

    for (final source in [
      dataSource,
      FlutterLocalNotificationDataSource(plugin),
    ]) {
      await source.show(title: '제목', body: '본문');
      await source.show(title: '제목', body: '본문');
    }

    expect(shownIds.toSet(), hasLength(4));
  });
}
