import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/common/utils/exception_utils.dart';
import 'package:studio_chance/data/data_sources/auth_data_source.dart';
import 'package:studio_chance/data/data_sources/non_fatal_error_recorder.dart';
import 'package:studio_chance/data/data_sources/user_data_source.dart';
import 'package:studio_chance/data/models/user_model.dart';
import 'package:studio_chance/data/models/user_store_info_model.dart';
import 'package:studio_chance/domain/entities/account_consent.dart';
import 'package:studio_chance/domain/entities/auth_info.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';
import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/domain/repository_interfaces/user_repository.dart';

part 'user_repository_impl.g.dart';

class UserRepositoryImpl implements UserRepository {
  final Logger _logger = Logger();

  final AuthDataSource _authDataSource;
  final UserDataSource _userDataSource;
  final NonFatalErrorRecorder _recordNonFatalError;

  UserRepositoryImpl({
    required this._authDataSource,
    required this._userDataSource,
    this._recordNonFatalError = recordNonFatalErrorToCrashlytics,
  });

  @override
  Future<Either<Exception, User>> fetchOrCreateUser(
    AuthInfo authInfo, {
    bool startOverIfDeleted = false,
  }) async {
    try {
      var userModel = await _userDataSource.getUser(authInfo.uid);
      if (userModel != null && userModel.isDeleted) {
        if (!startOverIfDeleted) {
          _logger.w('삭제된 계정이라 사용자 정보를 돌려주지 않음');
          return left(UserAccountDeletedException());
        }
        userModel = null;
      }
      if (userModel != null) {
        // 기다리지 않는다 — 오프라인에서는 연결될 때까지 끝나지 않아 앱이 스플래시에서 멈춘다.
        // 쓰기는 Firestore가 기기에 보관했다가 연결되면 보내고, 실패는 DataSource가 로그로 남긴다
        _userDataSource
            .recordLogin(userModel.id, authProviders: authInfo.authProviders)
            .ignore();
      } else {
        // 신규 유저
        final newUserModel = UserModel(
          id: authInfo.uid,
          name: authInfo.displayName ?? '이름 없음',
          email: authInfo.email ?? '',
          nickname: null,
          authProviders: authInfo.authProviders,
          // 계정 삭제가 Auth 계정을 지우기 전에 멈췄으면 둘 이상일 수 있다. 그때는 알 수 없다
          signUpProvider: authInfo.authProviders.singleOrNull,
          storeById: {},
        );

        await _userDataSource.createUser(newUserModel);
        userModel = newUserModel;
        _logger.i('신규 유저 DB 생성 완료: ${newUserModel.id}');
      }

      return right(userModel.toEntity());
    } catch (e, stackTrace) {
      _logger.e('fetchOrCreateUser 실패');
      // 본인 문서를 읽거나 만들지 못하면 스플래시에서 더 나아가지 못하고 문의할 수도 없다.
      // 다른 곳의 권한 거부와 달리 정상 흐름에서는 나지 않으므로 남긴다 (나머지는 DataSource가 남긴다)
      if (e is UserPermissionDeniedException && e.code == 'permission-denied') {
        unawaited(
          _recordNonFatalError.tryRecord(
            RedactedError(e),
            stackTrace,
            '사용자 정보 로딩 실패',
          ),
        );
      }
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, User?>> getCurrentUser() async {
    try {
      final authModel = _authDataSource.getCurrentUser();
      if (authModel == null) return right(null);

      final userModel = await _userDataSource.getUser(authModel.uid);
      if (userModel == null || userModel.isDeleted) return right(null);

      return right(userModel.toEntity());
    } catch (e) {
      _logger.e('getCurrentUser 실패');
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, void>> updateUser({
    required String uid,
    String? nickname,
  }) async {
    try {
      final Map<String, dynamic> updates = {};

      if (nickname != null) updates['nickname'] = nickname;

      if (updates.isEmpty) return right(null);

      await _userDataSource.updateUser(uid, updates);
      _logger.i('사용자 업데이트 완료:\nuid: $uid\n$updates');
      return right(null);
    } catch (e) {
      _logger.e('사용자 업데이트 실패\nuid: $uid');
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, void>> saveConsents({
    required String uid,
    required Map<ConsentType, bool> agreements,
  }) async {
    try {
      await _userDataSource.saveConsents(uid, agreements);

      _logger.i('동의 저장 완료\nuid: $uid, $agreements');
      return right(null);
    } catch (e) {
      _logger.e('동의 저장 실패\nuid: $uid, $agreements');
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, void>> addAnalyticsInstance({
    required String uid,
    required String instanceId,
  }) async {
    try {
      await _userDataSource.addAnalyticsInstance(uid, instanceId);
      return right(null);
    } catch (e) {
      _logger.e('앱 설치 ID 저장 실패\nuid: $uid');
      return left(toException(e));
    }
  }

  @override
  Stream<AccountConsent?> watchAccountConsent(String uid) =>
      _userDataSource.watchAccount(uid).map((account) {
        if (account == null) return null;
        return AccountConsent(
          agreedNoticeVersions: account.toEntity().agreedNoticeVersions,
          analyticsInstanceIds: account.analyticsInstanceIds,
        );
      });

  @override
  Stream<List<UserStoreInfo>> watchStoreInfos(String uid) => _userDataSource
      .watchStoreInfos(uid)
      .map(
        (storeInfos) => [
          for (final MapEntry(key: storeId, value: info) in storeInfos.entries)
            info.toEntity(storeId: storeId),
        ],
      );

  @override
  Future<Either<Exception, void>> updateStoreInfo({
    required String uid,
    required String storeId,
    StoreColor? color,
    String? memo,
  }) async {
    try {
      final Map<String, dynamic> data = {};

      if (memo != null) data['memo'] = memo;
      if (color != null) {
        // color.name은 Dart 식별자('green')를 반환하므로 toJson()으로 JSON 값('GREEN') 직렬화
        // (store_repository_impl.dart의 updateStore와 동일한 패턴)
        final colorJson =
            UserStoreInfoModel(
                  name: '',
                  role: UserRole.none,
                  color: color,
                  memo: '',
                ).toJson()['color']
                as String;
        data['color'] = colorJson;
      }

      if (data.isEmpty) return right(null);

      await _userDataSource.updateStoreInfo(uid, storeId, data);

      _logger.i('사용자 점포 설정 변경 완료\nuid: $uid, storeId: $storeId\n$data');
      return right(null);
    } catch (e) {
      _logger.e('사용자 점포 설정 변경 실패');
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, void>> updateStoreAlias({
    required String uid,
    required String storeId,
    required String? alias,
  }) async {
    try {
      // null은 DataSource가 필드를 지우는 값으로 바꾼다
      await _userDataSource.updateStoreInfo(uid, storeId, {'alias': alias});

      _logger.i('점포 별명 변경 완료\nuid: $uid, storeId: $storeId, alias: $alias');
      return right(null);
    } catch (e) {
      _logger.e('점포 별명 변경 실패');
      return left(toException(e));
    }
  }

  @override
  Future<Either<Exception, void>> markAccountDeleted(
    String uid, {
    required String? nickname,
  }) async {
    try {
      await _userDataSource.markAccountDeleted(uid, nickname: nickname);

      _logger.i('사용자 문서 정리 완료 (계정 삭제)\nuid: $uid');
      return right(null);
    } catch (e) {
      _logger.e('사용자 문서 정리 실패 (계정 삭제)');
      return left(toException(e));
    }
  }
}

@Riverpod(keepAlive: true)
UserRepository userRepository(Ref ref) {
  final authDataSource = ref.watch(authDataSourceProvider);
  final userDataSource = ref.watch(userDataSourceProvider);

  return UserRepositoryImpl(
    authDataSource: authDataSource,
    userDataSource: userDataSource,
  );
}
