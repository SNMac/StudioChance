import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/constants/data_constants.dart';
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

class _MockFirestore extends Mock implements FirebaseFirestore {}

class _MockSnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

class _MockSnapshotMetadata extends Mock implements SnapshotMetadata {}

// ignore: subtype_of_sealed_class
class _MockCollection extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _MockDocument extends Mock
    implements DocumentReference<Map<String, dynamic>> {}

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
    // 서로 읽는 문서에 다른 값이 섞이면 Rules가 가입을 거부한다 (ADR-0009)
    test('서로 읽는 문서에는 닉네임만, 본인 전용 문서에는 개인정보를 저장한다', () async {
      final user = _testUser();

      await dataSource.createUser(user);

      final profile = await fakeFirestore
          .collection('users')
          .doc(user.id)
          .get();
      expect(profile.data(), {'nickname': user.nickname});
      final account = (await fakeFirestore.accountRef(user.id).get()).data();
      expect(account?['email'], user.email);
      expect(account?['name'], user.name);
      expect(account?['authProviders'], user.authProviders);
    });

    test('저장한 가입 수단을 읽고, 다른 소셜 계정으로 로그인해도 바뀌지 않는다', () async {
      final user = _testUser().copyWith(signUpProvider: 'google.com');

      await dataSource.createUser(user);
      await dataSource.recordLogin(user.id, authProviders: ['apple.com']);

      final result = await dataSource.getUser(user.id);
      expect(result?.toEntity().signUpProvider, SocialProvider.google);
    });

    test('가입 수단을 모르면 필드를 남기지 않는다', () async {
      final user = _testUser();

      await dataSource.createUser(user);

      final account = (await fakeFirestore.accountRef(user.id).get()).data();
      expect(account, isNot(contains('signUpProvider')));
      final result = await dataSource.getUser(user.id);
      expect(result?.toEntity().signUpProvider, isNull);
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

    test('속한 점포의 정보를 점포별로 담는다', () async {
      final user = _testUser();
      await dataSource.createUser(user);
      await fakeFirestore.seedStoreInfo(user.id, 'store-1', {'memo': '메모'});
      await fakeFirestore.seedStoreInfo(user.id, 'store-2', {'role': 'ADMIN'});

      final result = await dataSource.getUser(user.id);

      expect(result?.storeById.keys, unorderedEquals(['store-1', 'store-2']));
      expect(result?.storeById['store-1']?.memo, '메모');
      expect(result?.storeById['store-2']?.role, UserRole.admin);
    });

    // 가입 중에는 두 문서를 읽는 사이에 계정이 만들어질 수 있다
    test('닉네임 문서만 먼저 보이면 본인 전용 정보를 다시 읽는다', () async {
      final uid = FakeFirestoreHelper.generateId();
      await fakeFirestore.collection('users').doc(uid).set({'nickname': null});

      final result = dataSource.getUser(uid);
      await fakeFirestore.accountRef(uid).set({
        'email': 'test@example.com',
        'name': '테스트 유저',
        'authProviders': <String>[],
      });

      expect((await result)?.email, 'test@example.com');
    });

    test('점포 목록만 서버에서 받지 못하면 점포가 없는 사용자로 보지 않고 실패한다', () async {
      final uid = FakeFirestoreHelper.generateId();
      await fakeFirestore.seedUser(uid);
      final userRef = fakeFirestore.collection('users').doc(uid);
      // 쿼리는 문서와 달리 서버에 닿지 못해도 실패하지 않고 기기에 있는 것만 돌려준다
      final cachedStoreInfos = await userRef
          .collection(userStoreInfosCollection)
          .get(const GetOptions(source: Source.cache));
      final firestore = _MockFirestore();
      final users = _MockCollection();
      final user = _MockDocument();
      final storeInfos = _MockCollection();
      when(() => firestore.collection('users')).thenReturn(users);
      when(() => users.doc(uid)).thenReturn(user);
      when(user.get).thenAnswer((_) => userRef.get());
      when(() => user.collection('private'))
          .thenReturn(userRef.collection('private'));
      when(() => user.collection(userStoreInfosCollection))
          .thenReturn(storeInfos);
      when(storeInfos.get).thenAnswer((_) async => cachedStoreInfos);

      await expectLater(
        UserFirestoreDataSource(firestore).getUser(uid),
        throwsA(isA<UserNetworkException>()),
      );
    });

    test('존재하지 않는 UID로 조회하면 null을 반환한다', () async {
      final result = await dataSource.getUser('nonexistent-uid');

      expect(result, isNull);
    });
  });

  // =========================================================================
  // updateUser
  // =========================================================================

  group('updateUser', () {
    test('닉네임만 바꾸고 나머지 정보는 유지한다', () async {
      final user = _testUser();
      await dataSource.createUser(user);

      await dataSource.updateUser(user.id, {'nickname': '새닉네임'});

      final updated = await dataSource.getUser(user.id);
      expect(updated?.nickname, '새닉네임');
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

    test('본인 전용 정보와 점포 항목을 모두 지운다', () async {
      final user = _testUser();
      await dataSource.createUser(user);
      await fakeFirestore.seedStoreInfo(user.id, 'store-1');

      await dataSource.markAccountDeleted(user.id, nickname: '닉네임');

      expect((await fakeFirestore.accountRef(user.id).get()).exists, isFalse);
      expect(await fakeFirestore.readStoreInfo(user.id, 'store-1'), isNull);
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

    test('계정 삭제 후 getUser는 삭제된 계정으로 구분해 반환한다', () async {
      final user = _testUser();
      await dataSource.createUser(user);

      await dataSource.markAccountDeleted(user.id, nickname: '닉네임');

      expect(
        await dataSource.getUser(user.id),
        UserModel.deleted(id: user.id, nickname: '닉네임'),
      );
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
  // getUserProfile
  // =========================================================================

  group('getUserProfile', () {
    // 다른 사용자의 본인 전용 문서는 Rules가 거부하므로 읽으려 하면 안 된다
    test('다른 사람도 읽을 수 있는 닉네임만 담아 반환한다', () async {
      final user = _testUser();
      await dataSource.createUser(user);
      await fakeFirestore.seedStoreInfo(user.id, 'store-1');

      final result = await dataSource.getUserProfile(user.id);

      expect(result, UserModel.profile(id: user.id, nickname: user.nickname));
    });

    test('삭제된 계정은 닉네임만 담아 반환한다', () async {
      final user = _testUser();
      await dataSource.createUser(user);
      await dataSource.markAccountDeleted(user.id, nickname: '닉네임');

      final result = await dataSource.getUserProfile(user.id);

      expect(result?.id, user.id);
      expect(result?.nickname, '닉네임');
      expect(result?.isDeleted, true);
    });

    test('문서가 없으면 null을 반환한다', () async {
      expect(await dataSource.getUserProfile('nonexistent-uid'), isNull);
    });
  });

  // =========================================================================
  // getStoreInfo
  // =========================================================================

  group('getStoreInfo', () {
    test('그 점포의 정보를 반환한다', () async {
      await fakeFirestore.seedStoreInfo('user-1', 'store-1', {'alias': '본점'});

      final result = await dataSource.getStoreInfo('user-1', 'store-1');

      expect(result?.name, '테스트 점포');
      expect(result?.alias, '본점');
    });

    test('속하지 않은 점포면 null을 반환한다', () async {
      expect(await dataSource.getStoreInfo('user-1', 'store-1'), isNull);
    });
  });

  // =========================================================================
  // recordLogin
  // =========================================================================

  group('recordLogin', () {
    test('authProviders를 갱신하고 lastLoginAt을 기록한다', () async {
      final user = _testUser();
      await dataSource.createUser(user);

      await dataSource.recordLogin(
        user.id,
        authProviders: ['google.com', 'apple.com'],
      );

      final account = (await fakeFirestore.accountRef(user.id).get()).data();
      expect(account?['authProviders'], ['google.com', 'apple.com']);
      expect(account?['lastLoginAt'], isNotNull);
    });
  });

  // =========================================================================
  // updateStoreInfo
  // =========================================================================

  group('updateStoreInfo', () {
    test('지정한 키만 갱신하고 같은 점포의 나머지 정보는 유지한다', () async {
      await fakeFirestore.seedStoreInfo('user-1', 'store-1');

      await dataSource.updateStoreInfo('user-1', 'store-1', {
        'color': 'BLUE',
        'memo': '새 메모',
      });

      final info = await fakeFirestore.readStoreInfo('user-1', 'store-1');
      expect(info?['color'], 'BLUE');
      expect(info?['memo'], '새 메모');
      expect(info?['name'], '테스트 점포');
      expect(info?['role'], 'STAFF');
    });

    test('값이 null인 키는 필드를 지운다', () async {
      await fakeFirestore.seedStoreInfo('user-1', 'store-1', {'alias': '본점'});

      await dataSource.updateStoreInfo('user-1', 'store-1', {'alias': null});

      final info = await fakeFirestore.readStoreInfo('user-1', 'store-1');
      expect(info?.containsKey('alias'), isFalse);
      expect(info?['name'], '테스트 점포');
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

    // 등록한 적이 없거나 다른 계정으로 넘어간 기기에서 로그아웃하면 Rules가 거부한다
    test('권한이 없어 지우지 못한 것은 Crashlytics에 남기지 않는다', () async {
      final firestore = _MockFirestore();
      final installations = _MockCollection();
      final installation = _MockDocument();
      when(() => firestore.collection('fcmInstallations'))
          .thenReturn(installations);
      when(() => installations.doc('phone')).thenReturn(installation);
      when(installation.delete).thenThrow(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );
      final recorded = <Object>[];

      await expectLater(
        UserFirestoreDataSource(
          firestore,
          recordNonFatalError: (error, _, _) async => recorded.add(error),
        ).deleteFcmInstallation('phone'),
        throwsA(isA<UserPermissionDeniedException>()),
      );

      expect(recorded, isEmpty);
    });
  });

  // =========================================================================
  // watchAccount
  // =========================================================================

  // 동의와 상관없는 변경에도 오므로 같은 값이 이어질 수 있다
  group('watchAccount', () {
    test('다른 기기에서 바꾼 동의가 온다', () async {
      const type = ConsentType.usageData;
      final user = _testUser();
      await dataSource.createUser(user);
      final agreed = dataSource
          .watchAccount(user.id)
          .map((account) => account?.toEntity().hasAgreedTo(type));

      final expectation = expectLater(
        agreed,
        emitsInOrder([false, emitsThrough(true), emitsThrough(false)]),
      );
      await pumpEventQueue();
      await dataSource.saveConsents(user.id, {type: true});
      await pumpEventQueue();
      await dataSource.saveConsents(user.id, {type: false});

      await expectation;
    });

    test('사용 데이터를 모으는 기기들의 앱 설치 ID가 온다', () async {
      final user = _testUser();
      await dataSource.createUser(user);
      final instanceIds = dataSource
          .watchAccount(user.id)
          .map((account) => account?.analyticsInstanceIds);

      final expectation = expectLater(
        instanceIds,
        emitsInOrder([
          isEmpty,
          emitsThrough(['phone']),
        ]),
      );
      await pumpEventQueue();
      await dataSource.addAnalyticsInstance(user.id, 'phone');

      await expectation;
    });

    test('계정이 삭제되면 null이 온다', () async {
      final user = _testUser();
      await dataSource.createUser(user);

      final expectation = expectLater(
        dataSource.watchAccount(user.id),
        emitsInOrder([isNotNull, emitsThrough(isNull)]),
      );
      await pumpEventQueue();
      await dataSource.markAccountDeleted(user.id, nickname: '닉네임');

      await expectation;
    });
  });

  // =========================================================================
  // watchStoreInfos
  // =========================================================================

  group('watchStoreInfos', () {
    test('관리자가 바꾼 역할과 추방이 온다', () async {
      final user = _testUser();
      await dataSource.createUser(user);
      await fakeFirestore.seedStoreInfo(user.id, 'store-1');
      await fakeFirestore.seedStoreInfo(user.id, 'store-2');
      final roles = dataSource
          .watchStoreInfos(user.id)
          .map((infos) => infos.map((id, info) => MapEntry(id, info.role)));

      final expectation = expectLater(
        roles,
        emitsInOrder([
          {'store-1': UserRole.staff, 'store-2': UserRole.staff},
          emitsThrough({'store-1': UserRole.viewer, 'store-2': UserRole.staff}),
          emitsThrough({'store-1': UserRole.viewer}),
        ]),
      );
      await pumpEventQueue();
      await fakeFirestore.storeInfoRef(user.id, 'store-1').update({
        'role': 'VIEWER',
      });
      await pumpEventQueue();
      await fakeFirestore.storeInfoRef(user.id, 'store-2').delete();

      await expectation;
    });

    // fake는 늘 서버에서 확인한 것으로 보내므로 스냅샷을 직접 만든다
    test('기기에만 있는 것은 거르고, 서버에서 확인되면 내용이 그대로여도 보낸다', () async {
      final firestore = _MockFirestore();
      final users = _MockCollection();
      final user = _MockDocument();
      final storeInfos = _MockCollection();
      final snapshots = StreamController<QuerySnapshot<Map<String, dynamic>>>();
      addTearDown(snapshots.close);
      when(() => firestore.collection('users')).thenReturn(users);
      when(() => users.doc('uid')).thenReturn(user);
      when(() => user.collection(userStoreInfosCollection))
          .thenReturn(storeInfos);
      // 켜지 않으면 마지막 스냅샷이 오지 않는다
      when(() => storeInfos.snapshots(includeMetadataChanges: true))
          .thenAnswer((_) => snapshots.stream);
      var receivedCount = 0;
      final subscription = UserFirestoreDataSource(firestore)
          .watchStoreInfos('uid')
          .listen((_) => receivedCount++);
      addTearDown(subscription.cancel);

      Future<int> countAfter({
        required bool isFromCache,
        required bool hasPendingWrites,
      }) async {
        final metadata = _MockSnapshotMetadata();
        when(() => metadata.isFromCache).thenReturn(isFromCache);
        when(() => metadata.hasPendingWrites).thenReturn(hasPendingWrites);
        final snapshot = _MockSnapshot();
        when(() => snapshot.metadata).thenReturn(metadata);
        when(() => snapshot.docs).thenReturn([]);
        snapshots.add(snapshot);
        await pumpEventQueue();
        return receivedCount;
      }

      expect(await countAfter(isFromCache: true, hasPendingWrites: false), 0);
      expect(await countAfter(isFromCache: false, hasPendingWrites: true), 0);
      expect(await countAfter(isFromCache: false, hasPendingWrites: false), 1);
    });

    test('권한을 잃으면 사용자 예외로 바꿔 알린다', () async {
      final firestore = _MockFirestore();
      final users = _MockCollection();
      final user = _MockDocument();
      final storeInfos = _MockCollection();
      when(() => firestore.collection('users')).thenReturn(users);
      when(() => users.doc('uid')).thenReturn(user);
      when(() => user.collection(userStoreInfosCollection))
          .thenReturn(storeInfos);
      when(() => storeInfos.snapshots(includeMetadataChanges: true)).thenAnswer(
        (_) => Stream.error(
          FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          ),
        ),
      );

      await expectLater(
        UserFirestoreDataSource(firestore).watchStoreInfos('uid'),
        emitsError(isA<UserPermissionDeniedException>()),
      );
    });
  });

  // =========================================================================
  // saveConsents
  // =========================================================================

  group('saveConsents', () {
    late String uid;

    setUp(() async {
      uid = FakeFirestoreHelper.generateId();
      await dataSource.createUser(_testUser(id: uid));
    });

    Future<Set<ConsentType>> readAgreed() async {
      final user = (await dataSource.getUser(uid))!.toEntity();
      return ConsentType.values.where(user.hasAgreedTo).toSet();
    }

    Future<Object?> readInstanceIds() async =>
        (await fakeFirestore.accountRef(uid).get())
            .data()?['analyticsInstanceIds'];

    test('가입한 직후에는 아무것도 동의하지 않은 상태다', () async {
      expect(await readAgreed(), isEmpty);
    });

    for (final type in ConsentType.values) {
      test('${type.name}: 동의하면 그 동의만 남고 철회하면 사라진다', () async {
        await dataSource.saveConsents(uid, {type: true});
        expect(await readAgreed(), {type});

        await dataSource.saveConsents(uid, {type: false});
        expect(await readAgreed(), isEmpty);
      });
    }

    test('여러 동의와 철회를 한 번에 저장하고, 넘기지 않은 동의는 그대로 둔다', () async {
      await dataSource.saveConsents(uid, {
        ConsentType.screenshot: true,
        ConsentType.usageData: true,
      });

      await dataSource.saveConsents(uid, {
        ConsentType.terms: true,
        ConsentType.usageData: false,
      });

      expect(await readAgreed(), {ConsentType.terms, ConsentType.screenshot});
    });

    // Rules가 받는 모양이다 (firestore.rules의 isValidConsent)
    test('안내문 버전과 동의 시각을 본인 전용 문서에 저장한다', () async {
      await dataSource.saveConsents(uid, {ConsentType.screenshot: true});

      final account = (await fakeFirestore.accountRef(uid).get()).data();
      expect(account?['screenshotConsent'], {
        'version': isA<int>(),
        'agreedAt': isA<Timestamp>(),
      });
    });

    // 앱 설치 ID가 사라진 것을 보고 Functions가 Analytics 데이터를 지운다
    test('사용 데이터 수집 동의를 철회하면 모든 기기의 앱 설치 ID도 지운다', () async {
      await dataSource.saveConsents(uid, {ConsentType.usageData: true});
      await dataSource.addAnalyticsInstance(uid, 'phone');
      await dataSource.addAnalyticsInstance(uid, 'tablet');

      await dataSource.saveConsents(uid, {ConsentType.usageData: false});

      expect(await readInstanceIds(), isNull);
    });

    test('스크린샷 전송 동의를 철회해도 앱 설치 ID는 남는다', () async {
      await dataSource.saveConsents(uid, {ConsentType.usageData: true});
      await dataSource.addAnalyticsInstance(uid, 'phone');

      await dataSource.saveConsents(uid, {ConsentType.screenshot: false});

      expect(await readInstanceIds(), ['phone']);
    });

    test('같은 기기의 앱 설치 ID를 다시 남겨도 하나만 있다', () async {
      await dataSource.addAnalyticsInstance(uid, 'phone');
      await dataSource.addAnalyticsInstance(uid, 'phone');

      expect(await readInstanceIds(), ['phone']);
    });

    test('다시 로그인해도 동의가 남아 있다', () async {
      await dataSource.saveConsents(uid, {ConsentType.usageData: true});

      await dataSource.recordLogin(uid, authProviders: ['apple.com']);

      expect(await readAgreed(), {ConsentType.usageData});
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
      await offlineFirestore.seedStoreInfo(user.id, 'store-1');
      await dataSource.saveFcmInstallation('fid-1', uid: user.id);
    });

    final writes = <String, Future<void> Function()>{
      '사용자 생성': () => dataSource.createUser(_testUser(id: 'user-2')),
      '닉네임 수정': () => dataSource.updateUser(user.id, {'nickname': '새 닉네임'}),
      '내 점포 설정 수정': () =>
          dataSource.updateStoreInfo(user.id, 'store-1', {'memo': '메모'}),
      '계정 삭제': () => dataSource.markAccountDeleted(user.id, nickname: '닉네임'),
      '동의': () =>
          dataSource.saveConsents(user.id, {ConsentType.screenshot: true}),
      '동의 철회': () =>
          dataSource.saveConsents(user.id, {ConsentType.usageData: false}),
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
