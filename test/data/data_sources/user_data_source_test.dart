import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/data/data_sources/user_data_source.dart';
import 'package:studio_chance/data/models/user_model.dart';
import 'package:studio_chance/data/models/user_store_info_model.dart';

import '../../helpers/fake_firestore_helper.dart';

// @Default([])와 @Default({})의 Freezed 기본값은 const []와 const {}로 생성됩니다.
// 런타임 타입이 _List<dynamic>/_Map<dynamic, dynamic>이 되어 fake_cloud_firestore가
// Map<String, dynamic>으로 캐스팅할 때 TypeError가 발생할 수 있습니다.
// 명시적으로 빈 컬렉션을 전달하여 올바른 제네릭 타입을 사용합니다.
UserModel _testUser({String? id}) => UserModel(
  id: id ?? FakeFirestoreHelper.generateId(),
  email: 'test@example.com',
  name: '테스트 유저',
  nickname: '닉네임',
  authProviders: <String>[],
  storeById: <String, UserStoreInfoModel>{},
);

/// 등록된 기기의 FID → 소유자 uid
Future<Map<String, dynamic>> _readInstallationOwners(
  FakeFirebaseFirestore firestore,
) async {
  final snapshot = await firestore.collection('fcmInstallations').get();
  return {for (final doc in snapshot.docs) doc.id: doc.data()['uid']};
}

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late UserFirestoreDataSource dataSource;

  setUp(() {
    fakeFirestore = FakeFirestoreHelper.create();
    dataSource = UserFirestoreDataSource(fakeFirestore);
  });

  // =========================================================================
  // createUser
  // =========================================================================

  group('createUser', () {
    test('사용자 문서를 생성한다', () async {
      final user = _testUser();

      await dataSource.createUser(user);

      final doc = await fakeFirestore.collection('users').doc(user.id).get();
      expect(doc.exists, true);
      expect(doc.data()?['email'], user.email);
      expect(doc.data()?['name'], user.name);
      expect(doc.data()?['nickname'], user.nickname);
    });
  });

  // =========================================================================
  // getUser
  // =========================================================================

  group('getUser', () {
    test('존재하는 사용자를 반환한다', () async {
      final user = _testUser();
      await dataSource.createUser(user);

      final result = await dataSource.getUser(user.id);

      expect(result, isNotNull);
      expect(result!.id, user.id);
      expect(result.email, user.email);
      expect(result.nickname, user.nickname);
    });

    test('존재하지 않는 UID로 조회하면 null을 반환한다', () async {
      final result = await dataSource.getUser('nonexistent-uid');

      expect(result, isNull);
    });

    test('deletedAt이 있는 사용자(삭제된 계정)는 null을 반환한다', () async {
      final user = _testUser();
      await fakeFirestore.collection('users').doc(user.id).set({
        'email': user.email,
        'name': user.name,
        'deletedAt': Timestamp.now(),
      });

      final result = await dataSource.getUser(user.id);
      expect(result, isNull);
    });
  });

  // =========================================================================
  // updateUser
  // =========================================================================

  group('updateUser', () {
    test('일반 필드를 업데이트한다', () async {
      final user = _testUser();
      await dataSource.createUser(user);

      await dataSource.updateUser(user.id, {'nickname': '새닉네임'});

      final updated = await dataSource.getUser(user.id);
      expect(updated?.nickname, '새닉네임');
      // update가 set(덮어쓰기)으로 바뀌면 지정하지 않은 필드가 사라진다
      expect(updated?.email, user.email);
      expect(updated?.name, user.name);
    });
  });

  // =========================================================================
  // markAccountDeleted
  // =========================================================================

  group('markAccountDeleted', () {
    test('문서를 닉네임과 deletedAt만 남도록 덮어쓴다', () async {
      final user = _testUser();
      await dataSource.createUser(user);

      await dataSource.markAccountDeleted(user.id, nickname: '닉네임');

      final doc = await fakeFirestore.collection('users').doc(user.id).get();
      expect(doc.data()?.keys.toSet(), {'nickname', 'deletedAt'});
      expect(doc.data()?['nickname'], '닉네임');
    });

    test('본인의 모든 기기 등록을 지우고 다른 사용자의 기기는 남긴다', () async {
      final user = _testUser();
      await dataSource.createUser(user);
      await dataSource.saveFcmInstallation('phone', uid: user.id);
      await dataSource.saveFcmInstallation('tablet', uid: user.id);
      await dataSource.saveFcmInstallation('other-phone', uid: 'other');

      await dataSource.markAccountDeleted(user.id, nickname: '닉네임');

      expect(await _readInstallationOwners(fakeFirestore), {
        'other-phone': 'other',
      });
    });

    test('계정 삭제 후 getUser는 null을 반환한다', () async {
      final user = _testUser();
      await dataSource.createUser(user);

      await dataSource.markAccountDeleted(user.id, nickname: '닉네임');

      expect(await dataSource.getUser(user.id), isNull);
    });

    // Auth 삭제만 실패해 같은 uid로 다시 로그인한 경우 (ADR-0005)
    test('같은 uid로 다시 만들면 새 사용자로 시작한다', () async {
      final user = _testUser();
      await dataSource.createUser(user);
      await dataSource.markAccountDeleted(user.id, nickname: '닉네임');

      await dataSource.createUser(user.copyWith(nickname: null));

      final result = await dataSource.getUser(user.id);
      expect(result, isNotNull);
      expect(result!.nickname, isNull);
      final doc = await fakeFirestore.collection('users').doc(user.id).get();
      expect(doc.data()?.containsKey('deletedAt'), false);
    });
  });

  // =========================================================================
  // getUserIncludingDeleted
  // =========================================================================

  group('getUserIncludingDeleted', () {
    test('일반 사용자는 그대로 반환한다', () async {
      final user = _testUser();
      await dataSource.createUser(user);

      final result = await dataSource.getUserIncludingDeleted(user.id);

      expect(result?.email, user.email);
      expect(result?.isDeleted, false);
    });

    test('삭제된 계정은 닉네임만 담아 반환한다', () async {
      final user = _testUser();
      await dataSource.createUser(user);
      await dataSource.markAccountDeleted(user.id, nickname: '닉네임');

      final result = await dataSource.getUserIncludingDeleted(user.id);

      expect(result?.id, user.id);
      expect(result?.nickname, '닉네임');
      expect(result?.isDeleted, true);
    });

    test('문서가 없으면 null을 반환한다', () async {
      final result = await dataSource.getUserIncludingDeleted(
        'nonexistent-uid',
      );

      expect(result, isNull);
    });
  });

  // =========================================================================
  // recordLogin
  // =========================================================================

  group('recordLogin', () {
    test('authProviders를 갱신하고 lastLoginAt을 기록한다', () async {
      final user = _testUser();
      await fakeFirestore.collection('users').doc(user.id).set({
        'email': user.email,
        'name': user.name,
        'authProviders': <String>['google.com'],
        'storeById': <String, dynamic>{},
      });

      await dataSource.recordLogin(
        user.id,
        authProviders: ['google.com', 'apple.com'],
      );

      final doc = await fakeFirestore.collection('users').doc(user.id).get();
      expect(doc.data()?['authProviders'], ['google.com', 'apple.com']);
      expect(doc.data()?['lastLoginAt'], isNotNull);
    });
  });

  // =========================================================================
  // updateStoreInfo
  // =========================================================================

  group('updateStoreInfo', () {
    test('지정한 키만 갱신하고 같은 점포의 나머지 정보는 유지한다', () async {
      final user = _testUser();
      await fakeFirestore.collection('users').doc(user.id).set({
        'email': user.email,
        'name': user.name,
        'authProviders': <String>[],
        'storeById': <String, dynamic>{
          'store-1': <String, dynamic>{
            'name': '테스트 점포',
            'role': 'ADMIN',
            'color': 'RED',
            'memo': '',
          },
        },
      });

      await dataSource.updateStoreInfo(user.id, 'store-1', {
        'color': 'BLUE',
        'memo': '새 메모',
      });

      final doc = await fakeFirestore.collection('users').doc(user.id).get();
      final storeInfo =
          (doc.data()?['storeById'] as Map<String, dynamic>)['store-1']
              as Map<String, dynamic>;
      expect(storeInfo['color'], 'BLUE');
      expect(storeInfo['memo'], '새 메모');
      expect(storeInfo['name'], '테스트 점포');
      expect(storeInfo['role'], 'ADMIN');
    });

    test('값이 null인 키는 필드를 지운다', () async {
      final user = _testUser();
      await fakeFirestore.collection('users').doc(user.id).set({
        'email': user.email,
        'name': user.name,
        'authProviders': <String>[],
        'storeById': <String, dynamic>{
          'store-1': <String, dynamic>{
            'name': '테스트 점포',
            'alias': '본점',
            'role': 'ADMIN',
            'color': 'RED',
            'memo': '',
          },
        },
      });

      await dataSource.updateStoreInfo(user.id, 'store-1', {'alias': null});

      final doc = await fakeFirestore.collection('users').doc(user.id).get();
      final storeInfo =
          (doc.data()?['storeById'] as Map<String, dynamic>)['store-1']
              as Map<String, dynamic>;
      expect(storeInfo.containsKey('alias'), isFalse);
      expect(storeInfo['name'], '테스트 점포');
    });
  });

  // =========================================================================
  // saveFcmInstallation / deleteFcmInstallation
  // =========================================================================

  group('saveFcmInstallation', () {
    test('기기의 소유자와 등록 시각을 저장한다', () async {
      await dataSource.saveFcmInstallation('phone', uid: 'u1');

      final doc = await fakeFirestore
          .collection('fcmInstallations')
          .doc('phone')
          .get();
      expect(doc.data()?.keys.toSet(), {'uid', 'updatedAt'});
      expect(doc.data()?['uid'], 'u1');
      expect(doc.data()?['updatedAt'], isA<Timestamp>());
    });

    test('같은 기기를 다른 사용자가 등록하면 소유자가 바뀐다', () async {
      await dataSource.saveFcmInstallation('phone', uid: 'u1');

      await dataSource.saveFcmInstallation('phone', uid: 'u2');

      expect(await _readInstallationOwners(fakeFirestore), {'phone': 'u2'});
    });
  });

  group('deleteFcmInstallation', () {
    test('지정한 기기만 지운다', () async {
      await dataSource.saveFcmInstallation('phone', uid: 'u1');
      await dataSource.saveFcmInstallation('tablet', uid: 'u1');

      await dataSource.deleteFcmInstallation('phone');

      expect(await _readInstallationOwners(fakeFirestore), {'tablet': 'u1'});
    });
  });

  // =========================================================================
  // 오프라인
  // =========================================================================

  group('오프라인이면 저장하지 않고 네트워크 오류로 실패한다', () {
    final user = _testUser(id: 'user-1');
    late OfflineFakeFirestore offlineFirestore;

    setUp(() async {
      offlineFirestore = OfflineFakeFirestore();
      dataSource = UserFirestoreDataSource(offlineFirestore);
      await dataSource.createUser(user);
      await dataSource.saveFcmInstallation('fid-1', uid: user.id);
    });

    final writes = <String, Future<void> Function()>{
      '닉네임 수정': () => dataSource.updateUser(user.id, {'nickname': '새 닉네임'}),
      '내 점포 설정 수정': () =>
          dataSource.updateStoreInfo(user.id, 'store-1', {'memo': '메모'}),
      '계정 삭제': () => dataSource.markAccountDeleted(user.id, nickname: '닉네임'),
    };
    for (final MapEntry(key: name, value: write) in writes.entries) {
      test(name, () async {
        await offlineFirestore.expectNotWrittenOffline<UserNetworkException>(
          write,
        );
      });
    }
  });
}
