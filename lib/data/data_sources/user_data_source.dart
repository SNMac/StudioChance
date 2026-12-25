import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/data/data_sources/firestore_data_source_base.dart';
import 'package:studio_chance/data/models/user_model.dart';

part 'user_data_source.g.dart';

abstract interface class UserDataSource {
  /// `uid`에 해당하는 사용자 조회
  /// - 삭제된 계정(`deletedAt` 존재)은 null. 같은 uid로 다시 로그인하면 새 사용자로 시작한다 (ADR-0005)
  Future<UserModel?> getUser(String uid);

  /// 삭제된 계정까지 포함한 사용자 조회 (예약 작성자처럼 다른 사람 이름 표시용)
  /// - 삭제된 계정은 닉네임만 담긴 [UserModel.deleted]로 반환한다
  Future<UserModel?> getUserIncludingDeleted(String uid);

  /// 사용자 생성
  Future<void> createUser(UserModel userModel);

  /// 일반 필드 업데이트 (`storeById` 수정 불가)
  Future<void> updateUser(String uid, Map<String, dynamic> data);

  /// 로그인 시점 정보 갱신 (`lastLoginAt`, `authProviders`)
  Future<void> recordLogin(String uid, {required List<String> authProviders});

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

  /// 계정 삭제: 사용자 문서를 `{nickname, deletedAt}`만 남도록 덮어쓰고 모든 기기 등록을 지운다
  /// - 문서를 지우지 않는 이유: 남은 예약의 작성자와 멤버 변동 알림 문구가 닉네임을 읽는다 (ADR-0005)
  Future<void> markAccountDeleted(String uid, {required String nickname});
}

class UserFirestoreDataSource extends FirestoreDataSourceBase
    implements UserDataSource {
  final FirebaseFirestore _firestore;

  UserFirestoreDataSource(this._firestore);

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

  /// 알림을 받을 기기 목록. 문서 ID가 FID(Firebase Installation ID)다 (ADR-0008).
  /// 이름은 Functions의 `FCM_INSTALLATIONS_COLLECTION`과 같아야 한다
  /// (계약 테스트 `functions/src/contract/shared_constants.test.ts`가 검사한다).
  CollectionReference<Map<String, dynamic>> get _fcmInstallations =>
      _firestore.collection('fcmInstallations');

  @override
  Future<UserModel?> getUser(String uid) async {
    final user = await getUserIncludingDeleted(uid);
    return user == null || user.isDeleted ? null : user;
  }

  @override
  Future<UserModel?> getUserIncludingDeleted(String uid) async {
    try {
      final docSnapshot = await _userDocRef(uid).get();
      final data = docSnapshot.data();
      if (!docSnapshot.exists || data == null) return null;

      if (data['deletedAt'] != null) {
        return UserModel.deleted(
          id: docSnapshot.id,
          nickname: data['nickname'] as String?,
        );
      }

      data['id'] = docSnapshot.id;
      return UserModel.fromJson(data);
    } catch (e) {
      throw handleFirestoreError(e);
    }
  }

  @override
  Future<void> createUser(UserModel userModel) async {
    try {
      final json = userModel.toJson();
      json['createdAt'] = FieldValue.serverTimestamp();
      json['updatedAt'] = FieldValue.serverTimestamp();
      json['lastLoginAt'] = FieldValue.serverTimestamp();

      await _userDocRef(userModel.id).set(json);
    } catch (e) {
      throw handleFirestoreError(e);
    }
  }

  @override
  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    try {
      final updates = Map<String, dynamic>.from(data);
      updates['updatedAt'] = FieldValue.serverTimestamp();

      await writeToServer(
        _firestore,
        (tx) => tx.update(_userDocRef(uid), updates),
      );
    } catch (e) {
      throw handleFirestoreError(e);
    }
  }

  @override
  Future<void> recordLogin(
    String uid, {
    required List<String> authProviders,
  }) async {
    try {
      await _userDocRef(uid).update({
        'authProviders': authProviders,
        'lastLoginAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw handleFirestoreError(e);
    }
  }

  @override
  Future<void> updateStoreInfo(
    String uid,
    String storeId,
    Map<String, dynamic> data,
  ) async {
    try {
      final Map<String, dynamic> updates = {};
      data.forEach((key, value) {
        updates['storeById.$storeId.$key'] = value ?? FieldValue.delete();
      });

      updates['updatedAt'] = FieldValue.serverTimestamp();

      await writeToServer(
        _firestore,
        (tx) => tx.update(_userDocRef(uid), updates),
      );
    } catch (e) {
      throw handleFirestoreError(e);
    }
  }

  @override
  Future<void> saveFcmInstallation(String fid, {required String uid}) async {
    try {
      await _fcmInstallations.doc(fid).set({
        'uid': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw handleFirestoreError(e);
    }
  }

  @override
  Future<void> deleteFcmInstallation(String fid) async {
    try {
      await _fcmInstallations.doc(fid).delete();
    } catch (e) {
      throw handleFirestoreError(e);
    }
  }

  @override
  Future<void> markAccountDeleted(
    String uid, {
    required String nickname,
  }) async {
    try {
      final installations = await _fcmInstallations
          .where('uid', isEqualTo: uid)
          .get();

      await writeToServer(_firestore, (tx) {
        // SetOptions 없이 덮어써서 이메일·이름·로그인 수단·storeById를 모두 지운다
        tx.set(_userDocRef(uid), {
          'nickname': nickname,
          'deletedAt': FieldValue.serverTimestamp(),
        });
        for (final installation in installations.docs) {
          tx.delete(installation.reference);
        }
      });
    } catch (e) {
      throw handleFirestoreError(e);
    }
  }
}

@Riverpod(keepAlive: true)
UserDataSource userDataSource(Ref ref) {
  return UserFirestoreDataSource(FirebaseFirestore.instance);
}
