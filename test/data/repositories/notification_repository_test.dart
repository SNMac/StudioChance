import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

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
}
