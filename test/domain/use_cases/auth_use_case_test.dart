import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/common/exceptions/auth_exceptions.dart';
import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/data/repositories/notification_repository_impl.dart';
import 'package:studio_chance/domain/entities/store_membership.dart';
import 'package:studio_chance/domain/use_cases/auth_use_case.dart';

import '../../helpers/fake_entities.dart';
import '../../helpers/either_expectations.dart';
import '../../helpers/mocks.dart';

void main() {
  late AuthUseCaseImpl useCase;
  late MockAuthRepository mockAuthRepo;
  late MockUserRepository mockUserRepo;
  late MockStoreUseCase mockStoreUseCase;

  setUpAll(() {
    registerFallbackValue(FakeAuthInfo());
    registerFallbackValue(SocialProvider.google);
  });

  setUp(() {
    mockAuthRepo = MockAuthRepository();
    mockUserRepo = MockUserRepository();
    mockStoreUseCase = MockStoreUseCase();
    useCase = AuthUseCaseImpl(
      authRepository: mockAuthRepo,
      userRepository: mockUserRepo,
      notificationRepository: MockNotificationRepository(),
      storeUseCase: mockStoreUseCase,
    );
  });

  // =========================================================================
  // fetchOrCreateUser
  // =========================================================================

  group('fetchOrCreateUser', () {
    test('Repository.fetchOrCreateUser를 위임하고 User를 반환한다', () async {
      when(() => mockUserRepo.fetchOrCreateUser(fakeAuthInfo))
          .thenAnswer((_) async => right(fakeUser));

      final result = await useCase.fetchOrCreateUser(fakeAuthInfo);

      expect(expectRight(result), fakeUser);
      verify(() => mockUserRepo.fetchOrCreateUser(fakeAuthInfo)).called(1);
      // 모든 로그인과 신규 가입이 느려지지 않도록 삭제된 계정일 때만 확인한다
      verifyNever(() => mockAuthRepo.isSessionValid());
    });

    group('삭제된 계정이면', () {
      late MockNotificationRepository mockNotificationRepo;
      final deleted = UserAccountDeletedException();

      setUp(() {
        mockNotificationRepo = MockNotificationRepository();
        useCase = AuthUseCaseImpl(
          authRepository: mockAuthRepo,
          userRepository: mockUserRepo,
          notificationRepository: mockNotificationRepo,
          storeUseCase: mockStoreUseCase,
        );
        when(() => mockUserRepo.fetchOrCreateUser(any()))
            .thenAnswer((_) async => left(deleted));
        when(
          () => mockUserRepo.fetchOrCreateUser(any(), startOverIfDeleted: true),
        ).thenAnswer((_) async => right(fakeUser));
        when(() => mockNotificationRepo.unregister()).thenAnswer((_) async {});
        when(() => mockAuthRepo.signOut()).thenAnswer((_) async {});
        when(() => mockAuthRepo.authStateChanges())
            .thenAnswer((_) => Stream.fromIterable([fakeAuthInfo, null]));
      });

      void verifyNotCreated() => verifyNever(
        () => mockUserRepo.fetchOrCreateUser(any(), startOverIfDeleted: true),
      );

      // 다른 기기에서 계정을 삭제한 뒤에도 남은 세션
      test('로그인이 더는 유효하지 않으면 사용자를 만들지 않고 로그아웃한다', () async {
        when(() => mockAuthRepo.isSessionValid())
            .thenAnswer((_) async => right(false));

        final result = await useCase.fetchOrCreateUser(fakeAuthInfo);

        expect(expectLeft(result), same(deleted));
        verify(() => mockAuthRepo.signOut()).called(1);
        verifyNotCreated();
      });

      // 계정 삭제가 로그인 정보를 지우기 전에 멈췄다
      test('로그인이 아직 유효하면 새 사용자로 시작한다', () async {
        when(() => mockAuthRepo.isSessionValid())
            .thenAnswer((_) async => right(true));

        final result = await useCase.fetchOrCreateUser(fakeAuthInfo);

        expect(expectRight(result), fakeUser);
        verifyNever(() => mockAuthRepo.signOut());
      });

      test('네트워크 오류로 확인하지 못하면 만들지도 로그아웃하지도 않는다', () async {
        final error = AuthNetworkException(message: '네트워크 오류');
        when(() => mockAuthRepo.isSessionValid())
            .thenAnswer((_) async => left(error));

        final result = await useCase.fetchOrCreateUser(fakeAuthInfo);

        expect(expectLeft(result), same(error));
        verifyNever(() => mockAuthRepo.signOut());
        verifyNotCreated();
      });

      test('로그인 화면에서 로그인했을 때도 새 사용자로 시작한다', () async {
        when(() => mockAuthRepo.signInWithGoogle())
            .thenAnswer((_) async => right(fakeAuthInfo));
        when(() => mockAuthRepo.isSessionValid())
            .thenAnswer((_) async => right(true));

        expect(expectRight(await useCase.signInWithGoogle()), fakeUser);
      });

      group('이 기기에서 쓰고 있던 계정일 때', () {
        setUp(() async {
          when(() => mockUserRepo.fetchOrCreateUser(any()))
              .thenAnswer((_) async => right(fakeUser));
          expectRight(await useCase.fetchOrCreateUser(fakeAuthInfo));
          when(() => mockUserRepo.fetchOrCreateUser(any()))
              .thenAnswer((_) async => left(deleted));
          when(() => mockAuthRepo.isSessionValid())
              .thenAnswer((_) async => right(true));
        });

        // 사용자 문서를 정리한 뒤 로그인 정보를 지우기까지 잠깐 로그인이 유효하다. 이때 만들면
        // 로그인 정보가 없는 문서에 이메일과 이름이 남는다
        test('로그인이 아직 유효해도 삭제하는 중으로 보고 만들지 않는다', () async {
          final result = await useCase.fetchOrCreateUser(fakeAuthInfo);

          expect(expectLeft(result), same(deleted));
          verifyNever(() => mockAuthRepo.signOut());
          verifyNotCreated();
        });

        test('로그아웃하고 다시 로그인하면 새 사용자로 시작한다', () async {
          await useCase.signOut();

          final result = await useCase.fetchOrCreateUser(fakeAuthInfo);

          expect(expectRight(result), fakeUser);
        });
      });
    });
  });

  // =========================================================================
  // signInWithGoogle
  // =========================================================================

  group('signInWithGoogle', () {
    test('Auth 성공 시 fetchOrCreateUser를 호출하고 User를 반환한다', () async {
      when(() => mockAuthRepo.signInWithGoogle())
          .thenAnswer((_) async => right(fakeAuthInfo));
      when(() => mockUserRepo.fetchOrCreateUser(fakeAuthInfo))
          .thenAnswer((_) async => right(fakeUser));

      final result = await useCase.signInWithGoogle();

      expect(expectRight(result), fakeUser);
      verify(() => mockUserRepo.fetchOrCreateUser(fakeAuthInfo)).called(1);
    });

    test('Auth 실패 시 left를 반환하고 UserRepository를 호출하지 않는다', () async {
      when(() => mockAuthRepo.signInWithGoogle())
          .thenAnswer((_) async => left(Exception('구글 로그인 실패')));

      final result = await useCase.signInWithGoogle();

      expectLeft(result);
      verifyNever(() => mockUserRepo.fetchOrCreateUser(any()));
    });

    test('UserRepository 실패 시 left를 전파한다', () async {
      when(() => mockAuthRepo.signInWithGoogle())
          .thenAnswer((_) async => right(fakeAuthInfo));
      when(() => mockUserRepo.fetchOrCreateUser(any()))
          .thenAnswer((_) async => left(Exception('유저 조회/생성 실패')));

      final result = await useCase.signInWithGoogle();

      expectLeft(result);
    });
  });

  // =========================================================================
  // signInWithApple
  // =========================================================================

  group('signInWithApple', () {
    test('Auth 성공 시 fetchOrCreateUser를 호출하고 User를 반환한다', () async {
      when(() => mockAuthRepo.signInWithApple())
          .thenAnswer((_) async => right(fakeAuthInfo));
      when(() => mockUserRepo.fetchOrCreateUser(fakeAuthInfo))
          .thenAnswer((_) async => right(fakeUser));

      final result = await useCase.signInWithApple();

      expect(expectRight(result), fakeUser);
      verify(() => mockUserRepo.fetchOrCreateUser(fakeAuthInfo)).called(1);
    });

    test('Auth 실패 시 left를 반환하고 UserRepository를 호출하지 않는다', () async {
      when(() => mockAuthRepo.signInWithApple())
          .thenAnswer((_) async => left(Exception('Apple 로그인 실패')));

      final result = await useCase.signInWithApple();

      expectLeft(result);
      verifyNever(() => mockUserRepo.fetchOrCreateUser(any()));
    });

    test('UserRepository 실패 시 left를 전파한다', () async {
      when(() => mockAuthRepo.signInWithApple())
          .thenAnswer((_) async => right(fakeAuthInfo));
      when(() => mockUserRepo.fetchOrCreateUser(any()))
          .thenAnswer((_) async => left(Exception('유저 조회/생성 실패')));

      final result = await useCase.signInWithApple();

      expectLeft(result);
    });
  });

  // =========================================================================
  // signOut
  // =========================================================================

  // 기기 정리가 어떻게 실패하든 로그아웃은 끝나야 하므로, 정리를 맡는
  // NotificationRepositoryImpl은 실제 구현을 쓰고 그 아래만 mock으로 둔다.
  group('signOut', () {
    late MockNotificationDataSource notificationDs;
    late MockUserDataSource userDs;
    late NotificationRepositoryImpl notificationRepo;

    setUp(() {
      notificationDs = MockNotificationDataSource();
      userDs = MockUserDataSource();
      notificationRepo = NotificationRepositoryImpl(
        notificationDataSource: notificationDs,
        localNotificationDataSource: MockLocalNotificationDataSource(),
        userDataSource: userDs,
      );
      useCase = AuthUseCaseImpl(
        authRepository: mockAuthRepo,
        userRepository: mockUserRepo,
        notificationRepository: notificationRepo,
        storeUseCase: mockStoreUseCase,
      );

      when(() => mockAuthRepo.signOut()).thenAnswer((_) async {});
      when(() => notificationDs.unregister()).thenAnswer((_) async {});
      when(() => userDs.deleteFcmInstallation(any())).thenAnswer((_) async {});
      when(() => userDs.saveFcmInstallation(any(), uid: any(named: 'uid')))
          .thenAnswer((_) async {});
    });

    test('마지막으로 등록한 기기를 지우고 FCM 등록을 해제한 뒤 로그아웃한다', () async {
      await notificationRepo.saveInstallation(uid: 'u1', fid: 'old-fid');
      await notificationRepo.saveInstallation(uid: 'u1', fid: 'new-fid');

      await useCase.signOut();

      // 로그아웃하면 Rules가 삭제를 막으므로 순서가 중요하다
      verifyInOrder([
        () => userDs.deleteFcmInstallation('new-fid'),
        () => notificationDs.unregister(),
        () => mockAuthRepo.signOut(),
      ]);
      verifyNever(() => userDs.deleteFcmInstallation('old-fid'));
    });

    test('이번 실행에서 등록한 적이 없으면 FID를 구해 그 기기 등록을 지운다', () async {
      when(() => notificationDs.getInstallationId())
          .thenAnswer((_) async => 'fid');

      await useCase.signOut();

      verifyInOrder([
        () => userDs.deleteFcmInstallation('fid'),
        () => notificationDs.unregister(),
        () => mockAuthRepo.signOut(),
      ]);
    });

    test('첫 실행에 남은 로그인은 기기 등록을 해제하지 않고 바로 지운다', () async {
      // 화면을 띄우기 전에 부르므로 서버를 기다리면 안 된다 (D9)
      await useCase.clearLeftoverSession();

      verifyNever(() => notificationDs.getInstallationId());
      verifyNever(() => userDs.deleteFcmInstallation(any()));
      verifyNever(() => notificationDs.unregister());
      verify(() => mockAuthRepo.signOut()).called(1);
    });

    test('기기를 지우지 못해도 FCM 등록을 해제하고 로그아웃한다', () async {
      // 이미 다른 계정으로 소유자가 넘어갔으면 Rules가 삭제를 거부한다
      when(() => userDs.deleteFcmInstallation(any()))
          .thenThrow(UserPermissionDeniedException(message: '권한 없음'));
      await notificationRepo.saveInstallation(uid: 'u1', fid: 'fid');

      await useCase.signOut();

      verify(() => notificationDs.unregister()).called(1);
      verify(() => mockAuthRepo.signOut()).called(1);
    });

    test('FCM 등록 해제에 실패해도 로그아웃한다', () async {
      when(() => notificationDs.unregister()).thenThrow(Exception('해제 실패'));
      await notificationRepo.saveInstallation(uid: 'u1', fid: 'fid');

      await useCase.signOut();

      verify(() => notificationDs.unregister()).called(1);

      verify(() => mockAuthRepo.signOut()).called(1);
    });

    // 아래 두 테스트는 시간을 앞당기려고 testWidgets를 쓴다
    testWidgets('오프라인이면 FCM 등록 해제를 시도하지 않고 로그아웃한다', (tester) async {
      // SDK가 뒤에서 해제를 계속 재시도하면 다음에 로그인한 계정의 등록이 밀리거나 풀린다
      when(() => userDs.deleteFcmInstallation(any()))
          .thenAnswer((_) => Completer<void>().future);
      await notificationRepo.saveInstallation(uid: 'u1', fid: 'fid');

      unawaited(useCase.signOut());
      await tester.pump(const Duration(seconds: 30));

      verifyNever(() => notificationDs.unregister());
      verify(() => mockAuthRepo.signOut()).called(1);
    });

    testWidgets('FCM 등록 해제가 끝나지 않아도 로그아웃한다', (tester) async {
      when(() => notificationDs.unregister())
          .thenAnswer((_) => Completer<void>().future);
      await notificationRepo.saveInstallation(uid: 'u1', fid: 'fid');

      unawaited(useCase.signOut());
      await tester.pump(const Duration(seconds: 30));

      verify(() => mockAuthRepo.signOut()).called(1);
    });
  });

  // =========================================================================
  // findStoresBlockingDeletion
  // =========================================================================

  group('findStoresBlockingDeletion', () {
    StoreMembership withStaff(String adminUid) => StoreMembership(
      roleByUid: {adminUid: UserRole.admin, 'staff-1': UserRole.staff},
    );

    test('다른 멤버가 있는 관리자 점포만 돌려주고 아무것도 쓰지 않는다', () async {
      final user = fakeUser.copyWith(
        storeInfos: [
          ...fakeUser.storeInfos,
          fakeUser.storeInfos.first.copyWith(id: 'store-solo', name: '혼자 점포'),
        ],
      );
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(user));
      when(() => mockStoreUseCase.getMembership('store-123'))
          .thenAnswer((_) async => right(withStaff(user.id)));
      when(() => mockStoreUseCase.getMembership('store-solo')).thenAnswer(
        (_) async =>
            right(StoreMembership(roleByUid: {user.id: UserRole.admin})),
      );

      final result = await useCase.findStoresBlockingDeletion();

      expect(expectRight(result), [(id: 'store-123', name: '테스트 점포')]);
      verifyNever(() => mockAuthRepo.prepareDeletion());
      verifyNever(() => mockAuthRepo.delete());
    });

    test('삭제 예정 점포는 다른 멤버가 있어도 막지 않는다', () async {
      final user = fakeUser.copyWith(
        storeInfos: [
          fakeUser.storeInfos.first.copyWith(deletedAt: DateTime.now()),
        ],
      );
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(user));
      when(() => mockStoreUseCase.getMembership('store-123'))
          .thenAnswer((_) async => right(withStaff(user.id)));

      final result = await useCase.findStoresBlockingDeletion();

      expect(expectRight(result), isEmpty);
    });

    test('로그인된 사용자가 없으면 실패한다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(null));

      final result = await useCase.findStoresBlockingDeletion();

      expect(expectLeft(result), isA<AuthUserNotFoundException>());
    });
  });

  // =========================================================================
  // delete
  // =========================================================================

  group('delete', () {
    // 스태프로 속한 점포 하나와 승인 대기 점포 하나를 더 가진 사용자
    final memberUser = fakeUser.copyWith(
      storeInfos: [
        ...fakeUser.storeInfos,
        fakeUser.storeInfos.first.copyWith(
          id: 'store-staff',
          role: UserRole.staff,
        ),
        fakeUser.storeInfos.first.copyWith(
          id: 'store-pending',
          role: UserRole.staff,
          isPending: true,
        ),
      ],
    );

    void verifyNothingWritten() {
      verifyNever(() => mockStoreUseCase.leaveStore(any()));
      verifyNever(() => mockStoreUseCase.cancelJoinRequest(any()));
      verifyNever(() => mockStoreUseCase.permanentlyDeleteStore(any()));
      verifyNever(
        () => mockUserRepo.markAccountDeleted(
          any(),
          nickname: any(named: 'nickname'),
        ),
      );
      verifyNever(() => mockAuthRepo.delete());
    }

    setUp(() {
      // 기본값: 관리자 점포가 혼자 쓰는 점포라 계정 삭제가 막히지 않고, 모든 단계가 성공한다
      when(() => mockStoreUseCase.getMembership(any())).thenAnswer(
        (_) async =>
            right(StoreMembership(roleByUid: {fakeUser.id: UserRole.admin})),
      );
      when(() => mockAuthRepo.prepareDeletion())
          .thenAnswer((_) async => right(null));
      when(() => mockStoreUseCase.leaveStore(any()))
          .thenAnswer((_) async => right(null));
      when(() => mockStoreUseCase.cancelJoinRequest(any()))
          .thenAnswer((_) async => right(null));
      when(() => mockStoreUseCase.permanentlyDeleteStore(any()))
          .thenAnswer((_) async => right(null));
      when(
        () => mockUserRepo.markAccountDeleted(
          any(),
          nickname: any(named: 'nickname'),
        ),
      ).thenAnswer((_) async => right(null));
      when(() => mockAuthRepo.delete()).thenAnswer((_) async => right(null));
    });

    test('다른 멤버가 있는 관리자 점포가 있으면 재인증도 하지 않고 막힌 점포 목록과 함께 실패한다', () async {
      final user = fakeUser.copyWith(
        storeInfos: [
          ...fakeUser.storeInfos,
          fakeUser.storeInfos.first.copyWith(id: 'store-solo', name: '혼자 점포'),
        ],
      );
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(user));
      when(() => mockStoreUseCase.getMembership('store-123')).thenAnswer(
        (_) async => right(
          StoreMembership(
            roleByUid: {user.id: UserRole.admin, 'staff-1': UserRole.staff},
          ),
        ),
      );

      final result = await useCase.delete();

      final error = expectLeft(result);
      expect(error, isA<StoreAdminHandoverRequiredException>());
      expect((error as StoreAdminHandoverRequiredException).stores, [
        (id: 'store-123', name: '테스트 점포'),
      ]);
      verifyNever(() => mockAuthRepo.prepareDeletion());
      verifyNothingWritten();
    });

    test('다른 멤버가 있어도 삭제 예정 점포는 계정 삭제를 막지 않고 영구 삭제한다', () async {
      // 복구는 관리자만 할 수 있어 관리자가 떠나면 남겨 둘 이유가 없다 (ADR-0007)
      final user = fakeUser.copyWith(
        storeInfos: [
          fakeUser.storeInfos.first.copyWith(deletedAt: DateTime.now()),
        ],
      );
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(user));
      when(() => mockStoreUseCase.getMembership('store-123')).thenAnswer(
        (_) async => right(
          StoreMembership(
            roleByUid: {user.id: UserRole.admin, 'staff-1': UserRole.staff},
          ),
        ),
      );

      final result = await useCase.delete();

      expectRight(result);
      verify(() => mockStoreUseCase.permanentlyDeleteStore('store-123'))
          .called(1);
    });

    test('관리자 점포 조회가 실패하면 아무것도 쓰지 않고 실패한다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(fakeUser));
      when(() => mockStoreUseCase.getMembership('store-123'))
          .thenAnswer((_) async => left(Exception('조회 실패')));

      final result = await useCase.delete();

      expectLeft(result);
      verifyNothingWritten();
    });

    test('재인증·Apple revoke가 중단되면 아무것도 쓰지 않고 실패한다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(memberUser));
      when(() => mockAuthRepo.prepareDeletion())
          .thenAnswer((_) async => left(Exception('재인증 취소')));

      final result = await useCase.delete();

      expectLeft(result);
      verifyNothingWritten();
    });

    test('점포 정리 → 사용자 문서 → Auth 순서로 지운다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(memberUser));

      final result = await useCase.delete();

      expectRight(result);
      verifyInOrder([
        () => mockAuthRepo.prepareDeletion(),
        () => mockStoreUseCase.leaveStore('store-staff'),
        () => mockStoreUseCase.cancelJoinRequest('store-pending'),
        () => mockStoreUseCase.permanentlyDeleteStore('store-123'),
        () => mockUserRepo.markAccountDeleted('user-123', nickname: '닉네임'),
        () => mockAuthRepo.delete(),
      ]);
    });

    test('관리자 점포는 나가지 않고, 멤버·승인 대기 점포는 영구 삭제하지 않는다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(memberUser));

      await useCase.delete();

      verifyNever(() => mockStoreUseCase.leaveStore('store-123'));
      verifyNever(() => mockStoreUseCase.leaveStore('store-pending'));
      verifyNever(() => mockStoreUseCase.permanentlyDeleteStore('store-staff'));
      verifyNever(
        () => mockStoreUseCase.permanentlyDeleteStore('store-pending'),
      );
    });

    // 승인 전에는 멤버가 아니라 Rules가 점포 수정을 거부해 계정 삭제가 실패한다
    test('승인 대기 중인 점포는 관리자 역할로 신청했어도 삭제하지 않고 신청을 취소한다', () async {
      final applicant = fakeUser.copyWith(
        storeInfos: [
          ...fakeUser.storeInfos,
          fakeUser.storeInfos.first.copyWith(
            id: 'store-pending',
            isPending: true,
          ),
        ],
      );
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(applicant));

      final result = await useCase.delete();

      expectRight(result);
      verify(() => mockStoreUseCase.cancelJoinRequest('store-pending'))
          .called(1);
      verifyNever(
        () => mockStoreUseCase.permanentlyDeleteStore('store-pending'),
      );
    });

    test('점포 나가기가 실패하면 사용자 문서와 Auth 계정을 지우지 않는다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(memberUser));
      when(() => mockStoreUseCase.leaveStore('store-staff'))
          .thenAnswer((_) async => left(Exception('나가기 실패')));

      final result = await useCase.delete();

      expectLeft(result);
      verifyNever(
        () => mockUserRepo.markAccountDeleted(
          any(),
          nickname: any(named: 'nickname'),
        ),
      );
      verifyNever(() => mockAuthRepo.delete());
    });

    test('관리자 점포 영구 삭제가 실패하면 사용자 문서와 Auth 계정을 지우지 않는다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(fakeUser));
      when(() => mockStoreUseCase.permanentlyDeleteStore('store-123'))
          .thenAnswer((_) async => left(Exception('점포 삭제 실패')));

      final result = await useCase.delete();

      expectLeft(result);
      verifyNever(
        () => mockUserRepo.markAccountDeleted(
          any(),
          nickname: any(named: 'nickname'),
        ),
      );
      verifyNever(() => mockAuthRepo.delete());
    });

    test('사용자 문서 정리가 실패하면 Auth 계정을 지우지 않는다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(fakeUser));
      when(
        () => mockUserRepo.markAccountDeleted(
          any(),
          nickname: any(named: 'nickname'),
        ),
      ).thenAnswer((_) async => left(Exception('문서 정리 실패')));

      final result = await useCase.delete();

      expectLeft(result);
      verifyNever(() => mockAuthRepo.delete());
    });

    // 가입을 마치지 않은 사용자다. 작성한 예약이 없어 이름을 남길 이유가 없다 (ADR-0005)
    test('닉네임이 없으면 소셜 계정 이름을 남기지 않는다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(fakeUser.copyWith(nickname: null)));

      await useCase.delete();

      verify(() => mockUserRepo.markAccountDeleted('user-123', nickname: null))
          .called(1);
    });

    test('현재 유저가 null이면 AuthUserNotFoundException을 반환한다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(null));

      final result = await useCase.delete();

      expect(expectLeft(result), isA<AuthUserNotFoundException>());
      verifyNever(() => mockAuthRepo.prepareDeletion());
      verifyNothingWritten();
    });

    test('getCurrentUser 실패 시 left를 전파한다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => left(Exception('조회 실패')));

      final result = await useCase.delete();

      expectLeft(result);
    });
  });

  // =========================================================================
  // unlinkProvider
  // =========================================================================

  group('unlinkProvider', () {
    void stubLinked(List<SocialProvider> linked) {
      when(() => mockAuthRepo.refreshLinkedProviders())
          .thenAnswer((_) async => right(linked));
    }

    void stubReauthenticate(Either<Exception, void> result) {
      when(() => mockAuthRepo.reauthenticate(provider: any(named: 'provider')))
          .thenAnswer((_) async => result);
    }

    setUp(() {
      when(() => mockAuthRepo.unlinkProvider(any()))
          .thenAnswer((_) async => right(null));
      when(() => mockAuthRepo.reauthenticateAndRevokeApple())
          .thenAnswer((_) async => right(null));
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(fakeUser));
    });

    test('해제할 계정이 아니라 남는 계정으로 인증한 뒤 해제한다', () async {
      stubLinked([SocialProvider.google, SocialProvider.apple]);
      stubReauthenticate(right(null));

      expectRight(await useCase.unlinkProvider(SocialProvider.google));

      verifyInOrder([
        () => mockAuthRepo.refreshLinkedProviders(),
        () => mockAuthRepo.reauthenticate(provider: SocialProvider.apple),
        () => mockAuthRepo.unlinkProvider(SocialProvider.google),
      ]);
      verifyNever(() => mockAuthRepo.reauthenticateAndRevokeApple());
    });

    test('Apple은 남는 계정으로 인증하고 Apple 토큰을 revoke한 뒤 해제한다', () async {
      stubLinked([SocialProvider.google, SocialProvider.apple]);
      stubReauthenticate(right(null));

      expectRight(await useCase.unlinkProvider(SocialProvider.apple));

      verifyInOrder([
        () => mockAuthRepo.reauthenticate(provider: SocialProvider.google),
        () => mockAuthRepo.reauthenticateAndRevokeApple(),
        () => mockAuthRepo.unlinkProvider(SocialProvider.apple),
      ]);
    });

    test('남는 계정으로 인증하지 못하면 Apple 토큰을 revoke하지 않는다', () async {
      stubLinked([SocialProvider.google, SocialProvider.apple]);
      stubReauthenticate(left(AuthCancelledException()));

      final result = await useCase.unlinkProvider(SocialProvider.apple);

      expect(expectLeft(result), isA<AuthCancelledException>());
      verifyNever(() => mockAuthRepo.reauthenticateAndRevokeApple());
      verifyNever(() => mockAuthRepo.unlinkProvider(any()));
    });

    test('Apple 인증을 취소하거나 revoke가 실패하면 해제하지 않는다', () async {
      stubLinked([SocialProvider.google, SocialProvider.apple]);
      stubReauthenticate(right(null));

      for (final error in [
        AuthCancelledException(),
        AuthUnknownException(message: 'invalid_client'),
      ]) {
        when(() => mockAuthRepo.reauthenticateAndRevokeApple())
            .thenAnswer((_) async => left(error));

        final result = await useCase.unlinkProvider(SocialProvider.apple);

        expect(expectLeft(result), same(error));
      }
      verifyNever(() => mockAuthRepo.unlinkProvider(any()));
    });

    test('남는 계정으로 인증하지 못하면 해제하지 않는다', () async {
      stubLinked([SocialProvider.google, SocialProvider.apple]);
      stubReauthenticate(left(AuthCancelledException()));

      final result = await useCase.unlinkProvider(SocialProvider.google);

      expect(expectLeft(result), isA<AuthCancelledException>());
      verifyNever(() => mockAuthRepo.unlinkProvider(any()));
    });

    test('하나만 남았으면 AuthLastProviderException으로 막고 인증도 하지 않는다', () async {
      stubLinked([SocialProvider.google]);

      final result = await useCase.unlinkProvider(SocialProvider.google);

      expect(expectLeft(result), isA<AuthLastProviderException>());
      verifyNever(
        () => mockAuthRepo.reauthenticate(provider: any(named: 'provider')),
      );
      verifyNever(() => mockAuthRepo.unlinkProvider(any()));
    });

    test('가입할 때 쓴 계정이면 AuthSignUpProviderException으로 막고 인증도 하지 않는다', () async {
      stubLinked([SocialProvider.google, SocialProvider.apple]);
      when(() => mockUserRepo.getCurrentUser()).thenAnswer(
        (_) async =>
            right(fakeUser.copyWith(signUpProvider: SocialProvider.google)),
      );

      final result = await useCase.unlinkProvider(SocialProvider.google);

      expect(expectLeft(result), isA<AuthSignUpProviderException>());
      verifyNever(
        () => mockAuthRepo.reauthenticate(provider: any(named: 'provider')),
      );
      verifyNever(() => mockAuthRepo.unlinkProvider(any()));
    });

    test('가입한 뒤에 연동한 계정은 해제한다', () async {
      stubLinked([SocialProvider.google, SocialProvider.apple]);
      stubReauthenticate(right(null));
      when(() => mockUserRepo.getCurrentUser()).thenAnswer(
        (_) async =>
            right(fakeUser.copyWith(signUpProvider: SocialProvider.google)),
      );

      expectRight(await useCase.unlinkProvider(SocialProvider.apple));

      verify(() => mockAuthRepo.unlinkProvider(SocialProvider.apple)).called(1);
    });

    test('가입 수단을 확인하지 못하면 해제하지 않는다', () async {
      stubLinked([SocialProvider.google, SocialProvider.apple]);
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => left(Exception('조회 실패')));

      expectLeft(await useCase.unlinkProvider(SocialProvider.google));

      verifyNever(() => mockAuthRepo.unlinkProvider(any()));
    });

    test('다른 기기에서 이미 해제했으면 성공으로 끝낸다', () async {
      stubLinked([SocialProvider.apple]);

      expectRight(await useCase.unlinkProvider(SocialProvider.google));

      verifyNever(() => mockAuthRepo.unlinkProvider(any()));
    });

    test('서버 상태를 확인하지 못하면 해제하지 않는다', () async {
      when(
        () => mockAuthRepo.refreshLinkedProviders(),
      ).thenAnswer((_) async => left(AuthNetworkException(message: '네트워크 오류')));

      final result = await useCase.unlinkProvider(SocialProvider.google);

      expect(expectLeft(result), isA<AuthNetworkException>());
      verifyNever(() => mockAuthRepo.unlinkProvider(any()));
    });
  });
}
