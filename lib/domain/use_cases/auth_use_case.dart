import 'package:fpdart/fpdart.dart';
import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/common/exceptions/auth_exceptions.dart';
import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/domain/entities/auth_info.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/domain/repository_interfaces/auth_repository.dart';
import 'package:studio_chance/domain/repository_interfaces/notification_repository.dart';
import 'package:studio_chance/domain/repository_interfaces/user_repository.dart';
import 'package:studio_chance/domain/use_cases/store_use_case.dart';
import 'package:studio_chance/domain/use_cases/use_case_helpers.dart';

/// 로그아웃한 것이 로그인 상태 스트림에 나타나기를 기다리는 최대 시간
const _signOutEventTimeout = Duration(seconds: 3);

abstract interface class AuthUseCase {
  /// 로그인 상태 변경 `Stream`
  Stream<AuthInfo?> authStateChanges();

  /// 인증 정보를 바탕으로 유저 조회/생성
  /// 앱 시작/로그인 상태 변경 시 Firebase Auth 세션과 Firestore User 문서를 연결하는
  /// 유일한 진입점. (AppAuthController에서 사용)
  ///
  /// 사용자 문서에 삭제 시각이 있으면 로그인이 아직 유효한지 서버에 확인한다 (ADR-0005)
  /// - 유효하지 않으면 다른 기기에서 삭제한 계정의 남은 세션이다. 문서를 만들지 않고 로그아웃한다
  /// - 유효하면 계정 삭제가 로그인 정보를 지우기 전에 멈춘 것이므로 새 사용자로 시작한다
  /// - 이 기기에서 쓰고 있던 계정이면 유효해도 만들지 않고 `UserAccountDeletedException`으로 실패한다.
  ///   지금 이 기기나 다른 기기에서 삭제하고 있어 로그인 정보가 곧 지워진다
  /// - 네트워크 오류로 확인하지 못하면 만들지 않고 그 오류로 실패한다
  Future<Either<Exception, User>> fetchOrCreateUser(AuthInfo authInfo);

  /// Google 로그인
  Future<Either<Exception, User>> signInWithGoogle();

  /// Apple 로그인
  Future<Either<Exception, User>> signInWithApple();

  /// 로그아웃
  Future<void> signOut();

  /// 앱 설치 후 첫 실행에 남아 있는 로그인을 지운다 (D9)
  /// - 화면을 띄우기 전에 부르므로 [signOut]과 달리 기기 등록을 해제하지 않는다.
  ///   이 설치에서는 등록한 적이 없고, 해제는 서버 응답을 기다린다
  Future<void> clearLeftoverSession();

  /// 계정 삭제를 막는 점포(다른 멤버가 있는 관리자 점포). 비어 있으면 삭제할 수 있다.
  /// 계정 삭제 화면을 열기 전에 확인 화면과 안내 화면 중 무엇을 보일지 정하는 데 쓴다
  Future<Either<Exception, List<StoreRef>>> findStoresBlockingDeletion();

  /// 계정 삭제. 즉시 확정되며 되돌릴 수 없다 (ADR-0005)
  /// - 다른 멤버가 있는 점포의 관리자이면 아무것도 쓰지 않고
  ///   `StoreAdminHandoverRequiredException`(막힌 점포 목록 포함)으로 실패한다.
  ///   화면을 연 뒤에 멤버가 늘었을 수 있어 [findStoresBlockingDeletion]과 별개로 다시 확인한다
  /// - 재인증하고, Apple이 연동되어 있으면 Apple 토큰을 revoke한다
  /// - 멤버인 점포는 모두 나가고, 승인 대기 중인 신청은 모두 취소한다
  /// - 혼자 쓰는 관리자 점포와 관리자로 있는 삭제 예정 점포는 영구 삭제한다
  /// - 사용자 문서에는 닉네임만 남기고, 마지막으로 Auth 계정을 지운다
  /// - 중간에 실패하면 실패한 단계에 따라 남는 상태가 다르다 (되돌리지 않는다)
  ///   - 재인증·Apple revoke 전: 아무것도 바뀌지 않는다
  ///   - 점포 정리 중: 사용자 문서가 그대로라 다음 로그인에서 기존 사용자로 돌아온다.
  ///     일부 점포만 정리되었을 수 있고, Apple 토큰은 이미 revoke되었다
  ///     (다음 Apple 로그인에서 동의 화면이 다시 뜰 뿐 같은 계정으로 들어온다)
  ///   - 사용자 문서를 덮어쓴 뒤: 다음 로그인에서 새 사용자로 시작한다
  /// - 메일로 받은 요청은 `functions/src/users/delete_account.ts`가 같은 규칙으로 지운다.
  ///   규칙을 바꾸면 함께 바꾼다
  Future<Either<Exception, void>> delete();

  /// 현재 계정에 연동된 소셜 계정(로그인 방법)
  List<SocialProvider> getLinkedProviders();

  /// 소셜 계정 연동. 이메일이 달라도 되고 uid는 바뀌지 않는다
  /// - 이미 다른 계정으로 가입된 소셜 계정이면 `AuthCredentialAlreadyInUseException`
  Future<Either<Exception, void>> linkProvider(SocialProvider provider);

  /// 소셜 계정 연동 해제
  /// - 지금 로그인에 쓴 계정도 해제할 수 있으므로, **남는 계정으로 인증해** 다음에도
  ///   로그인할 수 있는지 확인한 뒤에만 해제한다. 인증하지 못하면 아무것도 바뀌지 않는다
  /// - 하나만 남았으면 `AuthLastProviderException`. 다른 기기에서 먼저 해제했을 수 있어
  ///   서버의 최신 상태로 판단한다
  /// - 가입할 때 쓴 소셜 계정이면 `AuthSignUpProviderException`
  /// - Apple이면 남는 계정으로 인증한 다음 Apple로도 인증해 Apple 토큰을 revoke한 뒤 해제한다.
  ///   해제한 뒤에는 revoke에 쓸 값을 얻을 수 없어, 나중에 계정을 삭제해도 Apple 쪽 연결이 남는다
  ///   - Apple 인증이나 revoke가 실패하면 해제하지 않는다
  ///   - revoke한 뒤 해제가 실패하면 연동은 남고 토큰만 revoke된 상태가 된다. 다음 Apple 로그인에서
  ///     동의 화면이 다시 뜰 뿐이고 다시 해제할 수 있으므로 되돌리지 않는다
  Future<Either<Exception, void>> unlinkProvider(SocialProvider provider);
}

class AuthUseCaseImpl implements AuthUseCase {
  final AuthRepository _authRepository;
  final UserRepository _userRepository;
  final NotificationRepository _notificationRepository;
  final StoreUseCase _storeUseCase;

  /// 이 기기에서 쓰고 있는 계정. 사용자 정보를 읽으면 채우고 로그아웃하면 비운다.
  /// 로그인 상태를 구독하는 동안 이 객체가 유지되므로 앱을 켜 둔 동안 남아 있다
  String? _activeUid;

  AuthUseCaseImpl({
    required this._authRepository,
    required this._userRepository,
    required this._notificationRepository,
    required this._storeUseCase,
  });

  @override
  Stream<AuthInfo?> authStateChanges() {
    return _authRepository.authStateChanges();
  }

  @override
  Future<Either<Exception, User>> fetchOrCreateUser(AuthInfo authInfo) {
    // 로그인할 때는 로그인 화면과 currentUserProvider가 함께 부른다. 확인하는 사이 다른 쪽이
    // 새 사용자를 만들어도 쓰고 있던 계정으로 보지 않도록 시작할 때의 값으로 판단한다
    final wasActive = _activeUid == authInfo.uid;

    return TaskEither(() => _userRepository.fetchOrCreateUser(authInfo))
        .orElse(
          (error) => error is UserAccountDeletedException
              ? _resolveDeletedAccount(authInfo, error, wasActive: wasActive)
              : TaskEither.left(error),
        )
        .map((user) {
          _activeUid = authInfo.uid;
          return user;
        })
        .run();
  }

  /// 삭제된 계정으로 로그인되어 있을 때 새 사용자로 시작하거나 로그아웃한다 ([fetchOrCreateUser])
  TaskEither<Exception, User> _resolveDeletedAccount(
    AuthInfo authInfo,
    UserAccountDeletedException error, {
    required bool wasActive,
  }) {
    return TaskEither(() => _authRepository.isSessionValid())
        .flatMap((isValid) {
          if (!isValid) {
            return TaskEither(() async {
              await _signOutAndWaitForEvent();
              return left(error);
            });
          }
          if (wasActive) return TaskEither.left(error);
          return TaskEither(
            () => _userRepository.fetchOrCreateUser(
              authInfo,
              startOverIfDeleted: true,
            ),
          );
        });
  }

  /// 로그아웃하고, 그것이 로그인 상태 스트림에 나타날 때까지 기다린다.
  ///
  /// 먼저 실패를 돌려주면 `currentUserProvider`가 로그인하지 않은 상태로 바뀌기 전에 잠깐 오류가
  /// 되어 스플래시에 '사용자 정보를 불러오지 못했습니다'가 깜빡인다
  Future<void> _signOutAndWaitForEvent() async {
    final signedOut = _authRepository.authStateChanges().firstWhere(
      (authInfo) => authInfo == null,
      orElse: () => null,
    );
    await signOut();
    await signedOut.timeout(_signOutEventTimeout, onTimeout: () => null);
  }

  @override
  Future<Either<Exception, User>> signInWithGoogle() async {
    final authResult = await _authRepository.signInWithGoogle();

    return authResult.fold((error) => left(error), (authInfo) async {
      return await fetchOrCreateUser(authInfo);
    });
  }

  @override
  Future<Either<Exception, User>> signInWithApple() async {
    final authResult = await _authRepository.signInWithApple();

    return authResult.fold((error) => left(error), (authInfo) async {
      return await fetchOrCreateUser(authInfo);
    });
  }

  @override
  Future<void> signOut() async {
    _activeUid = null;
    // 로그아웃한 뒤에는 이 기기의 등록을 지울 권한이 없으므로 먼저 해제한다
    await _notificationRepository.unregister();
    await _authRepository.signOut();
  }

  @override
  Future<void> clearLeftoverSession() async {
    _activeUid = null;
    await _authRepository.signOut();
  }

  @override
  Future<Either<Exception, List<StoreRef>>> findStoresBlockingDeletion() {
    return getCurrentUserOrThrow(_userRepository)
        .flatMap(_storesBlockingDeletion)
        .run();
  }

  @override
  Future<Either<Exception, void>> delete() {
    return getCurrentUserOrThrow(_userRepository).flatMap((currentUser) {
      // 막힐 사람에게 재인증 창부터 띄우지 않도록 점포 확인을 먼저 한다 (둘 다 쓰기 없음)
      // 사용자 문서는 점포 정리가 끝난 뒤에 덮어쓴다 — 덮어쓴 뒤로는 다음 로그인이 새 사용자가 된다
      return _ensureNoSharedAdminStores(currentUser)
          .flatMap((_) => TaskEither(() => _authRepository.prepareDeletion()))
          .flatMap(
            (_) => _cleanUpStores(
              currentUser,
              only: {_StoreCleanup.cancelJoinRequest, _StoreCleanup.leave},
            ),
          )
          .flatMap(
            (_) => _cleanUpStores(
              currentUser,
              only: {_StoreCleanup.permanentlyDelete},
            ),
          )
          .flatMap(
            (_) => TaskEither(
              () => _userRepository.markAccountDeleted(
                currentUser.id,
                nickname: currentUser.nickname,
              ),
            ),
          )
          .flatMap((_) => TaskEither(() => _authRepository.delete()));
    }).run();
  }

  /// 다른 멤버가 있는 관리자 점포가 하나라도 있으면 실패한다.
  ///
  /// 관리자가 없는 점포가 남지 않도록 관리자 위임이나 점포 삭제를 먼저 하게 한다.
  /// 계정 삭제의 어떤 쓰기보다 먼저 실행해야 막혔을 때 아무것도 바뀌지 않는다.
  TaskEither<Exception, void> _ensureNoSharedAdminStores(User currentUser) {
    return _storesBlockingDeletion(currentUser).flatMap((blocked) {
      if (blocked.isEmpty) return TaskEither.right(null);

      return TaskEither.left(
        StoreAdminHandoverRequiredException(
          stores: blocked,
          message:
              '다른 멤버가 있는 관리자 점포가 있어 계정을 삭제할 수 없습니다: '
              '${blocked.map((store) => store.id).join(', ')}',
        ),
      );
    });
  }

  /// 다른 멤버가 있는 관리자 점포.
  ///
  /// 승인 대기자는 멤버가 아니므로 세지 않는다 (영구 삭제가 신청 기록까지 정리한다).
  /// 삭제 예정 점포는 다른 멤버가 있어도 막지 않는다 — 복구는 관리자만 할 수 있어
  /// 관리자가 떠나면 남겨 둘 이유가 없으므로 영구 삭제한다 (ADR-0007)
  TaskEither<Exception, List<StoreRef>> _storesBlockingDeletion(
    User currentUser,
  ) {
    final adminStoreInfos = currentUser.storeInfos.where(
      (info) => info.canManageStore,
    );

    return TaskEither.traverseList(
      adminStoreInfos.toList(),
      (info) => TaskEither(() => _storeUseCase.getMembership(info.id)).map(
        (membership) => (
          info: info,
          hasOtherMembers:
              membership?.hasMembersOtherThan(currentUser.id) ?? false,
        ),
      ),
    ).map(
      (results) => results
          .where((result) => result.hasOtherMembers)
          .map((result) => (id: result.info.id, name: result.info.displayName))
          .toList(),
    );
  }

  /// 점포 중 [only]에 해당하는 정리만 차례로 한다 (정리 방법은 [_StoreCleanup.of])
  ///
  /// 하나라도 실패하면 그 시점에서 나머지를 진행하지 않고 에러를 반환한다.
  TaskEither<Exception, void> _cleanUpStores(
    User currentUser, {
    required Set<_StoreCleanup> only,
  }) {
    return currentUser.storeInfos.fold(
      TaskEither<Exception, void>.right(null),
      (acc, info) {
        final cleanup = _StoreCleanup.of(info);
        if (!only.contains(cleanup)) return acc;

        return acc.flatMap(
          (_) => TaskEither(
            () => switch (cleanup) {
              _StoreCleanup.cancelJoinRequest =>
                _storeUseCase.cancelJoinRequest(info.id),
              _StoreCleanup.leave => _storeUseCase.leaveStore(info.id),
              // 관리자 계정이 사라지면 복구할 사람이 없으므로 삭제 예정을 거치지 않는다
              _StoreCleanup.permanentlyDelete =>
                _storeUseCase.permanentlyDeleteStore(info.id),
            },
          ),
        );
      },
    );
  }

  @override
  List<SocialProvider> getLinkedProviders() {
    return _authRepository.getLinkedProviders();
  }

  @override
  Future<Either<Exception, void>> linkProvider(SocialProvider provider) {
    return _authRepository.linkProvider(provider);
  }

  @override
  Future<Either<Exception, void>> unlinkProvider(SocialProvider provider) {
    return TaskEither(() => _authRepository.refreshLinkedProviders())
        .flatMap<void>((linked) {
          // 다른 기기에서 이미 해제했다
          if (!linked.contains(provider)) return TaskEither.right(null);

          final remaining = linked.where((p) => p != provider).firstOrNull;
          if (remaining == null) {
            return TaskEither.left(AuthLastProviderException());
          }

          return getCurrentUserOrThrow(_userRepository)
              .flatMap<void>(
                (user) => user.signUpProvider == provider
                    ? TaskEither.left(AuthSignUpProviderException())
                    : TaskEither.right(null),
              )
              .flatMap(
                (_) => TaskEither(
                  () => _authRepository.reauthenticate(provider: remaining),
                ),
              )
              .flatMap<void>(
                (_) => provider == SocialProvider.apple
                    ? TaskEither(
                        () => _authRepository.reauthenticateAndRevokeApple(),
                      )
                    : TaskEither.right(null),
              )
              .flatMap(
                (_) =>
                    TaskEither(() => _authRepository.unlinkProvider(provider)),
              );
        })
        .run();
  }
}

/// 계정 삭제 때 점포마다 하는 정리
enum _StoreCleanup {
  /// 승인 대기 중. 관리자 역할로 신청했어도 아직 멤버가 아니라 점포를 삭제할 권한이 없다
  cancelJoinRequest,

  /// 관리자가 아닌 멤버. 멤버십을 남겨 두면 보이지 않는 멤버가 관리자의 계정 삭제를 막는다
  leave,

  /// 관리자. [AuthUseCaseImpl._ensureNoSharedAdminStores]를 통과했다면 혼자 쓰는 점포이거나
  /// 삭제 예정 점포다
  permanentlyDelete;

  static _StoreCleanup of(UserStoreInfo info) {
    if (info.isPending) return cancelJoinRequest;
    if (info.role == UserRole.admin) return permanentlyDelete;
    return leave;
  }
}
