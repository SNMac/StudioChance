import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_chance/constants/data_constants.dart';

/// DataSource 계층 테스트용 [FakeFirebaseFirestore] 헬퍼
///
/// 실제 Firebase 프로세스 없이 메모리 안에서 Firestore DataSource 로직을 검증한다.
///
/// ### 테스트 격리 원칙
/// - setUp에서 [create]로 새 인스턴스를 만들면 각 테스트가 빈 DB에서 시작한다.
/// - tearDown 없이도 테스트 간 데이터 오염이 생기지 않는다.
///
/// ### 에뮬레이터로 옮기지 않은 이유 (#43)
/// `cloud_firestore`는 플랫폼 채널로 네이티브 SDK를 부르므로 `flutter test`에서는
/// 에뮬레이터에 붙을 수 없다. 옮기려면 `integration_test`를 기기에서 돌리고 CI에
/// Android 에뮬레이터가 필요한데, 앱의 쿼리는 항상 존재하는 필드에 거는 등호·범위
/// 조건뿐이라 fake와 결과가 갈릴 여지가 작다. Rules는 `functions/src/rules/`가,
/// Functions의 쿼리는 `functions/src/queries/`가 실제 에뮬레이터에서 검증한다.
///
/// 앱에 다음 쿼리가 생기면 이 판단을 다시 한다. fake와 실제가 갈리는 곳이 주로 여기다.
/// - 없을 수 있는 필드에 거는 `where`·`orderBy` (실제 Firestore는 그 필드가 없는 문서를 뺀다)
/// - `isNull`·`isNotEqualTo`·`whereNotIn` 조건
/// - `collectionGroup` 쿼리
///
/// ### 인덱스
/// fake도 에뮬레이터도 인덱스를 검증하지 않고 유효한 쿼리를 모두 실행한다.
/// 단일 필드 인덱스는 Firestore가 필드마다 자동으로 만들므로 챙길 것이 없다.
/// 복합 인덱스가 필요한 쿼리(등호 조건과 다른 필드의 범위·정렬, 여러 필드의 범위·정렬)나
/// `collectionGroup` 쿼리를 추가하면 dev 프로젝트에서 실행해 확인한 뒤, 인덱스를
/// 저장소의 `firestore.indexes.json`에 적고 `firebase.json`의 `firestore.indexes`에
/// 그 경로를 등록해 prod에도 배포한다 (`docs/operations.md`). 콘솔이나 오류 링크로
/// dev에만 만든 인덱스는 prod에 생기지 않는다.
///
/// ### fake_cloud_firestore 알려진 제한사항
/// - `FieldValue.serverTimestamp()`: 패키지 내부 clock으로 대체되어 null이 아닌 실제 Timestamp를 반환한다
/// - `AggregateQuery.count()`: 3.x 이상에서 지원하며, 이하 버전은 테스트가 실패할 수 있다
/// - Firestore Security Rules: 적용되지 않는다
/// - `runTransaction`: 핸들러를 한 번만 실행하고(충돌 재시도 없음), 핸들러가 실패해도 앞서 한 쓰기를
///   되돌리지 않는다. 없는 문서를 `update`해도 트랜잭션은 성공하고, 오류는 트랜잭션 밖에서
///   처리되지 않은 비동기 오류로 난다
/// - `where(field, isNull: true)`: 필드가 아예 없는 문서도 매치시킨다. 실제 Firestore는
///   필터 대상 필드가 없는 문서를 결과에서 제외하므로, 이 필터에 의존하는 쿼리는
///   테스트를 통과해도 실제 환경에서 빈 결과를 낸다 (getStoreByInviteCode에서 실제로 발생.
///   이 쿼리는 지금 Functions의 lookupInviteCode로 옮겨져 에뮬레이터 테스트가 지킨다).
class FakeFirestoreHelper {
  static int _generatedIdCount = 0;

  /// 격리된 FakeFirebaseFirestore 인스턴스를 만든다.
  ///
  /// 각 테스트의 setUp에서 호출해 깨끗한 상태로 시작한다.
  static FakeFirebaseFirestore create() => FakeFirebaseFirestore();

  /// 겹치지 않는 문서 ID를 만든다. 실패 메시지에서 구분하기 쉽도록 차례로 센 번호를 쓴다.
  static String generateId() => 'id-${++_generatedIdCount}';
}

/// 나눠 저장된 사용자 정보(ADR-0009)를 테스트에서 읽고 쓰는 도우미
extension FakeUserDocuments on FakeFirebaseFirestore {
  DocumentReference<Map<String, dynamic>> accountRef(String uid) =>
      collection('users').doc(uid).collection('private').doc('account');

  DocumentReference<Map<String, dynamic>> storeInfoRef(
    String uid,
    String storeId,
  ) =>
      collection('users')
          .doc(uid)
          .collection(userStoreInfosCollection)
          .doc(storeId);

  /// 점포에 속하지 않은 사용자
  Future<void> seedUser(String uid) async {
    await collection('users').doc(uid).set({'nickname': '닉네임'});
    await accountRef(uid).set({
      'email': 'test@example.com',
      'name': '테스트 유저',
      'authProviders': <String>[],
    });
  }

  /// [uid]가 [storeId] 점포에 속하도록 점포 항목을 넣는다. [overrides]로 일부 값을 바꾼다
  Future<void> seedStoreInfo(
    String uid,
    String storeId, [
    Map<String, dynamic> overrides = const {},
  ]) => storeInfoRef(uid, storeId).set({
    'name': '테스트 점포',
    'role': 'STAFF',
    'color': 'RED',
    'memo': '',
    ...overrides,
  });

  /// [uid]의 [storeId] 점포 항목. 없으면 null
  Future<Map<String, dynamic>?> readStoreInfo(
    String uid,
    String storeId,
  ) async => (await storeInfoRef(uid, storeId).get()).data();
}

/// 오프라인 기기처럼 동작하는 [FakeFirebaseFirestore]
///
/// 실제 SDK와 같이 트랜잭션은 `unavailable`로 실패하고, `set`·`update`·`delete`·`WriteBatch`는
/// 실패하지 않고 기기에 남는다. [isOffline]을 켜기 전에는 평소처럼 동작하므로 먼저 데이터를 넣는다.
class OfflineFakeFirestore extends FakeFirebaseFirestore {
  bool isOffline = false;

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    if (isOffline) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
    }
    return super.runTransaction(
      transactionHandler,
      timeout: timeout,
      maxAttempts: maxAttempts,
    );
  }

  /// 오프라인에서 [write]가 [E]로 실패하고, 연결된 뒤 전송될 쓰기도 남기지 않는지 확인한다
  Future<void> expectNotWrittenOffline<E extends Exception>(
    Future<void> Function() write,
  ) async {
    // fake의 트랜잭션은 안에서 한 쓰기가 끝나기를 기다리지 않는다
    await pumpEventQueue();
    final before = _storedDocuments();
    isOffline = true;

    await expectLater(write(), throwsA(isA<E>()));

    await pumpEventQueue();
    expect(_storedDocuments(), before);
  }

  /// 저장된 문서 전체. [dump]에는 `doc()`으로 참조만 만든 빈 경로도 들어 있어 뺀다
  Object? _storedDocuments() => _withoutEmptyMaps(jsonDecode(dump()));

  static Object? _withoutEmptyMaps(Object? node) {
    if (node is! Map) return node;
    final entries = {
      for (final MapEntry(:key, :value) in node.entries)
        key: _withoutEmptyMaps(value),
    }..removeWhere((_, value) => value == null);
    return entries.isEmpty ? null : entries;
  }
}
