import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:studio_chance/data/models/user_model.dart';
import 'package:studio_chance/data/repositories/store_repository_impl.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';

import '../../helpers/fake_models.dart';
import '../../helpers/either_expectations.dart';
import '../../helpers/mocks.dart';

void main() {
  late StoreRepositoryImpl repository;
  late MockStoreDataSource mockStoreDataSource;
  late MockUserDataSource mockUserDataSource;

  setUp(() {
    mockStoreDataSource = MockStoreDataSource();
    mockUserDataSource = MockUserDataSource();
    repository = StoreRepositoryImpl(
      storeDataSource: mockStoreDataSource,
      userDataSource: mockUserDataSource,
    );
  });

  group('removeMember', () {
    test('StoreDataSource.removeMember에 storeId와 uid를 그대로 전달한다', () async {
      when(() => mockStoreDataSource.removeMember(any(), any()))
          .thenAnswer((_) async {});

      final result = await repository.removeMember(
        storeId: 'store-123',
        uid: 'user-456',
      );

      expectRight(result);
      verify(() => mockStoreDataSource.removeMember('store-123', 'user-456'))
          .called(1);
    });

    test('DataSource가 예외를 던지면 left를 반환한다', () async {
      when(() => mockStoreDataSource.removeMember(any(), any()))
          .thenThrow(Exception('삭제 실패'));

      final result = await repository.removeMember(
        storeId: 'store-123',
        uid: 'user-456',
      );

      expectLeft(result);
    });
  });

  group('getStore 멤버 조회', () {
    test('멤버 사용자 문서를 네트워크 오류로 못 읽으면 멤버를 빼지 않고 실패한다', () async {
      // 깨진 문서만 건너뛴다 — 네트워크 오류까지 삼키면 멤버가 조용히 사라져 보인다
      when(() => mockStoreDataSource.getStore('store-123'))
          .thenAnswer((_) async => fakeStoreModel);
      when(() => mockUserDataSource.getUserProfile('user-123'))
          .thenThrow(UserNetworkException(message: '오프라인'));

      final result = await repository.getStore('store-123');

      expect(expectLeft(result), isA<UserNetworkException>());
    });

    // 기다리는 쪽이 없는 오류는 Crashlytics에 치명 오류로 남는다. 테스트에서는 실패가 된다
    test('멤버와 승인 대기자 조회가 모두 실패해도 처리되지 않은 오류를 남기지 않는다', () async {
      when(() => mockStoreDataSource.getStore('store-123')).thenAnswer(
        (_) async => fakeStoreModel.copyWith(
          waitingMemberById: {
            'user-waiting': fakeStoreModel.memberById['user-123']!,
          },
        ),
      );
      when(() => mockUserDataSource.getUserProfile('user-123')).thenAnswer(
        (_) => Future.delayed(
          const Duration(milliseconds: 1),
          () => throw UserNetworkException(message: '멤버'),
        ),
      );
      when(
        () => mockUserDataSource.getUserProfile('user-waiting'),
      ).thenAnswer((_) async => throw UserNetworkException(message: '승인 대기자'));

      final result = await repository.getStore('store-123');

      expect(expectLeft(result), isA<UserNetworkException>());
      await pumpEventQueue();
    });

    test('삭제된 계정은 멤버에서 뺀다', () async {
      when(() => mockStoreDataSource.getStore('store-123'))
          .thenAnswer((_) async => fakeStoreModel);
      when(() => mockUserDataSource.getUserProfile('user-123')).thenAnswer(
        (_) async => UserModel.deleted(id: 'user-123', nickname: '떠난 직원'),
      );

      final store = expectRight(await repository.getStore('store-123'))!;

      expect(store.memberInfos, isEmpty);
    });
  });
}
