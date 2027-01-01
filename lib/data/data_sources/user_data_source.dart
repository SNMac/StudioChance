import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/data/data_sources/firestore_data_source_base.dart';
import 'package:studio_chance/data/models/consent_model.dart';
import 'package:studio_chance/data/models/user_model.dart';
import 'package:studio_chance/data/models/user_store_info_model.dart';

part 'user_data_source.g.dart';

/// 사용자 정보는 읽을 수 있는 사람에 따라 세 곳에 나눠 저장한다 (ADR-0009)
/// - `users/{uid}`: 닉네임과 삭제 여부. 로그인한 사용자가 서로 읽는다
/// - `users/{uid}/private/account`: 이메일·이름·로그인 수단·가입 수단·동의 기록. 본인만 읽는다
/// - `users/{uid}/storeInfos/{storeId}`: 내 점포 항목. 본인과 그 점포의 관리자만 읽는다
abstract interface class UserDataSource {
  /// 본인 정보 조회. 다른 사용자는 Rules가 거부하므로 [getUserProfile]을 쓴다
  /// - 문서가 없으면 null. 삭제된 계정(`deletedAt` 존재)은 `isDeleted`로 구분해 반환한다
  Future<UserModel?> getUser(String uid);

  /// 다른 사용자의 이름 표시용 조회 (멤버, 예약 작성자)
  /// - 닉네임만 담긴 [UserModel.profile]로 반환한다. 삭제된 계정도 `isDeleted`로 구분해 반환한다
  Future<UserModel?> getUserProfile(String uid);

  /// 본인의 점포 항목 하나. 속하지 않은 점포면 null
  Future<UserStoreInfoModel?> getStoreInfo(String uid, String storeId);

  /// 사용자 생성
  Future<void> createUser(UserModel userModel);

  /// 다른 사람에게도 보이는 정보 수정 (닉네임)
  Future<void> updateUser(String uid, Map<String, dynamic> data);

  /// 로그인 시점 정보 갱신 (`lastLoginAt`, `authProviders`)
  Future<void> recordLogin(String uid, {required List<String> authProviders});

  /// 값이 true인 동의는 저장하고 false인 동의는 철회해 기록을 지운다 (ADR-0010).
  /// 한 번에 쓰므로 일부만 저장되지 않는다
  /// - 사용 데이터 수집 동의를 철회하면 모든 기기의 앱 설치 ID도 함께 지운다
  Future<void> saveConsents(String uid, Map<ConsentType, bool> agreements);

  /// 사용 데이터를 모으는 이 기기의 앱 설치 ID를 계정 문서에 남긴다. 이미 있으면 그대로 둔다
  Future<void> addAnalyticsInstance(String uid, String instanceId);

  /// 본인 전용 정보(계정 문서)를 지켜본다. 서버에서 받은 것만 오고, 문서가 없으면 null이다.
  /// 닉네임과 점포는 담기지 않는다
  Stream<UserModel?> watchAccount(String uid);

  /// 본인의 점포 항목 전체(점포 ID → 항목)를 지켜본다. 점포의 관리자가 바꾼 것도 온다.
  /// 서버에서 확인한 것만 오고, 바뀐 것이 없어도 다시 올 수 있다
  Stream<Map<String, UserStoreInfoModel>> watchStoreInfos(String uid);

  /// 점포 정보 업데이트 — 값이 null인 필드는 지운다
  Future<void> updateStoreInfo(
    String uid,
    String storeId,
    Map<String, dynamic> data,
  );

  /// 알림을 받을 기기([fid])의 소유자를 [uid]로 저장한다.
  /// - 다른 사용자의 기기로 등록되어 있었다면 소유자가 옮겨 온다 (ADR-0008)
  Future<void> saveFcmInstallation(String fid, {required String uid});

  /// 기기 등록 삭제
  Future<void> deleteFcmInstallation(String fid);

  /// 계정 삭제: 사용자 문서를 `{nickname, deletedAt}`만 남도록 덮어쓰고 본인 전용 정보·점포 항목과
  /// 모든 기기 등록을 지운다
  /// - 문서를 지우지 않는 이유: 남은 예약의 작성자와 멤버 변동 알림 문구가 닉네임을 읽는다 (ADR-0005)
  Future<void> markAccountDeleted(String uid, {required String? nickname});
}

/// 사용 데이터를 모으는 기기들의 앱 설치 ID 목록. Functions가 이 목록에서 사라진 ID의 데이터를
/// 지우므로 Functions의 `ANALYTICS_INSTANCE_IDS_FIELD`·firestore.rules와 같아야 한다
/// (계약 테스트 `functions/src/contract/shared_constants.test.ts`가 검사한다).
const String _analyticsInstanceIdsField = 'analyticsInstanceIds';

class UserFirestoreDataSource extends FirestoreDataSourceBase
    implements UserDataSource {
  final FirebaseFirestore _firestore;

  UserFirestoreDataSource(this._firestore, {super.recordNonFatalError});

  @override
  String get errorLogTag => 'User Firestore Error';

  @override
  bool isDomainException(Object e) => e is UserException;

  @override
  Exception buildParsingException(String message) =>
      UserDataParsingException(message: message);

  @override
  Exception mapFirebaseCode(String code, String message) => switch (code) {
    'permission-denied' || 'unauthenticated' => UserPermissionDeniedException(
      message: message,
      code: code,
    ),
    'not-found' => UserNotFoundException(message: message, code: code),
    'already-exists' => UserAlreadyExistsException(
      message: message,
      code: code,
    ),
    'resource-exhausted' => UserResourceExhaustedException(
      message: message,
      code: code,
    ),
    'unavailable' ||
    'deadline-exceeded' => UserNetworkException(message: message, code: code),
    'aborted' || 'failed-precondition' => UserTransactionException(
      message: message,
      code: code,
    ),
    'cancelled' => UserCancelledException(message: message, code: code),
    _ => UserUnknownException(message: message, code: code),
  };

  DocumentReference<Map<String, dynamic>> _userDocRef(String uid) {
    return _firestore.collection('users').doc(uid);
  }

  DocumentReference<Map<String, dynamic>> _accountDocRef(String uid) =>
      _userDocRef(uid).collection('private').doc('account');

  CollectionReference<Map<String, dynamic>> _storeInfosRef(String uid) =>
      _userDocRef(uid).collection(userStoreInfosCollection);

  /// 알림을 받을 기기 목록. 문서 ID가 FID(Firebase Installation ID)다 (ADR-0008).
  /// 이름은 Functions의 `FCM_INSTALLATIONS_COLLECTION`과 같아야 한다
  /// (계약 테스트 `functions/src/contract/shared_constants.test.ts`가 검사한다).
  CollectionReference<Map<String, dynamic>> get _fcmInstallations =>
      _firestore.collection('fcmInstallations');

  @override
  Future<UserModel?> getUser(String uid) async {
    try {
      final docsFuture = Future.wait([
        _userDocRef(uid).get(),
        _accountDocRef(uid).get(),
      ]);
      // 위 조회가 먼저 실패하면 이 결과는 기다리지 않는다. 그때 처리되지 않은 오류로 남지 않게 한다
      final storeInfosFuture = _storeInfosRef(uid).get()..ignore();

      final [profileDoc, accountDoc] = await docsFuture;
      final profile = profileDoc.data();
      if (profile == null) return null;
      if (profile['deletedAt'] != null) {
        return UserModel.deleted(
          id: uid,
          nickname: profile['nickname'] as String?,
        );
      }
      // 두 문서는 함께 만들어지지만 따로 읽으므로, 그 사이에 가입하면 한쪽만 보인다
      final account =
          accountDoc.data() ?? (await _accountDocRef(uid).get()).data();
      final storeInfos = await storeInfosFuture;
      // 쿼리는 문서와 달리 서버에 닿지 못해도 실패하지 않고 기기에 있는 것만 돌려준다.
      // 그대로 쓰면 점포가 없는 사용자로 보이고, 계정 삭제가 점포 정리를 건너뛴다
      if (storeInfos.docs.isEmpty &&
          storeInfos.metadata.isFromCache &&
          !profileDoc.metadata.isFromCache) {
        throw UserNetworkException(message: '점포 목록을 서버에서 받지 못했습니다: $uid');
      }

      return UserModel.fromJson({
        ...?account,
        ...profile,
        'id': uid,
        'storeById': {for (final doc in storeInfos.docs) doc.id: doc.data()},
      });
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<UserModel?> getUserProfile(String uid) async {
    try {
      final data = (await _userDocRef(uid).get()).data();
      if (data == null) return null;

      return UserModel.profile(
        id: uid,
        nickname: data['nickname'] as String?,
        isDeleted: data['deletedAt'] != null,
      );
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<UserStoreInfoModel?> getStoreInfo(String uid, String storeId) async {
    try {
      final data = (await _storeInfosRef(uid).doc(storeId).get()).data();
      return data == null ? null : UserStoreInfoModel.fromJson(data);
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<void> createUser(UserModel userModel) async {
    try {
      await writeToServer(_firestore, (tx) {
        tx.set(_userDocRef(userModel.id), userModel.toProfileJson());
        tx.set(_accountDocRef(userModel.id), {
          ...userModel.toAccountJson(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'lastLoginAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    try {
      await writeToServer(
        _firestore,
        (tx) => tx.update(_userDocRef(uid), data),
      );
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<void> recordLogin(
    String uid, {
    required List<String> authProviders,
  }) async {
    try {
      await _accountDocRef(uid).update({
        'authProviders': authProviders,
        'lastLoginAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<void> saveConsents(
    String uid,
    Map<ConsentType, bool> agreements,
  ) async {
    String fieldOf(ConsentType type) => switch (type) {
      ConsentType.terms => 'termsConsent',
      ConsentType.screenshot => 'screenshotConsent',
      ConsentType.usageData => 'usageDataConsent',
    };
    try {
      await writeToServer(
        _firestore,
        (tx) => tx.update(_accountDocRef(uid), {
          for (final MapEntry(key: type, value: isAgreed) in agreements.entries)
            fieldOf(type): isAgreed
                ? ConsentModel.agreedNow(version: type.noticeVersion)
                : FieldValue.delete(),
          if (agreements[ConsentType.usageData] == false)
            _analyticsInstanceIdsField: FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        }),
      );
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<void> addAnalyticsInstance(String uid, String instanceId) async {
    try {
      await writeToServer(
        _firestore,
        (tx) => tx.update(_accountDocRef(uid), {
          _analyticsInstanceIdsField: FieldValue.arrayUnion([instanceId]),
        }),
      );
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Stream<UserModel?> watchAccount(String uid) => _accountDocRef(uid)
      .snapshots()
      .where((doc) => !doc.metadata.isFromCache)
      .map((doc) {
        final account = doc.data();
        return account == null
            ? null
            : UserModel.fromJson({...account, 'id': uid});
      })
      .handleError((Object e, StackTrace stackTrace) {
        Error.throwWithStackTrace(
          handleFirestoreError(e, stackTrace),
          stackTrace,
        );
      });

  /// 기기에만 있는 것은 거른다. 그것을 보고 다시 읽으면 서버에는 아직 달라진 것이 없을 수 있다
  ///
  /// 거른 뒤 서버에서 확인됐다는 사실은 내용이 그대로여서 메타데이터 변경으로만 온다.
  /// `includeMetadataChanges`를 켜지 않으면 Firestore가 그것을 보내지 않아 거른 변경을 놓친다
  @override
  Stream<Map<String, UserStoreInfoModel>> watchStoreInfos(String uid) =>
      _storeInfosRef(uid)
          .snapshots(includeMetadataChanges: true)
          .where(
            (storeInfos) =>
                !storeInfos.metadata.isFromCache &&
                !storeInfos.metadata.hasPendingWrites,
          )
          .map(
            (storeInfos) => {
              for (final doc in storeInfos.docs)
                doc.id: UserStoreInfoModel.fromJson(doc.data()),
            },
          )
          .handleError((Object e, StackTrace stackTrace) {
            Error.throwWithStackTrace(
              handleFirestoreError(e, stackTrace),
              stackTrace,
            );
          });

  @override
  Future<void> updateStoreInfo(
    String uid,
    String storeId,
    Map<String, dynamic> data,
  ) async {
    try {
      await writeToServer(
        _firestore,
        (tx) => tx.update(_storeInfosRef(uid).doc(storeId), {
          for (final MapEntry(:key, :value) in data.entries)
            key: value ?? FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        }),
      );
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<void> saveFcmInstallation(String fid, {required String uid}) async {
    try {
      await _fcmInstallations.doc(fid).set({
        'uid': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<void> deleteFcmInstallation(String fid) async {
    try {
      await _fcmInstallations.doc(fid).delete();
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<void> markAccountDeleted(
    String uid, {
    required String? nickname,
  }) async {
    try {
      final installations = await _fcmInstallations
          .where('uid', isEqualTo: uid)
          .get();
      final storeInfos = await _storeInfosRef(uid).get();

      await writeToServer(_firestore, (tx) {
        tx.set(_userDocRef(uid), {
          'nickname': nickname,
          'deletedAt': FieldValue.serverTimestamp(),
        });
        tx.delete(_accountDocRef(uid));
        // 점포는 이미 정리했지만, 남은 항목이 있으면 같은 uid로 다시 시작할 때 되살아난다
        for (final storeInfo in storeInfos.docs) {
          tx.delete(storeInfo.reference);
        }
        for (final installation in installations.docs) {
          tx.delete(installation.reference);
        }
      });
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }
}

@Riverpod(keepAlive: true)
UserDataSource userDataSource(Ref ref) {
  return UserFirestoreDataSource(FirebaseFirestore.instance);
}
