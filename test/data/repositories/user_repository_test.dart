import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/data/models/user_model.dart';
import 'package:studio_chance/data/repositories/user_repository_impl.dart';
import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/domain/entities/auth_info.dart';

import '../../helpers/either_expectations.dart';
import '../../helpers/mocks.dart';

void main() {
  late UserRepositoryImpl repository;
  late MockAuthDataSource mockAuthDs;
  late MockUserDataSource mockUserDs;

  setUp(() {
    mockAuthDs = MockAuthDataSource();
    mockUserDs = MockUserDataSource();
    repository = UserRepositoryImpl(
      authDataSource: mockAuthDs,
      userDataSource: mockUserDs,
    );
  });

  group('fetchOrCreateUser - 기존 사용자', () {
    const authInfo = AuthInfo(
      uid: 'user-123',
      email: 'test@example.com',
      displayName: '테스트',
      authProviders: ['google.com'],
    );

    setUp(() {
      when(() => mockUserDs.getUser('user-123')).thenAnswer(
        (_) async => const UserModel(
          id: 'user-123',
          email: 'test@example.com',
          name: '테스트',
        ),
      );
    });

    test('오프라인이라 로그인 기록 저장이 끝나지 않아도 사용자를 반환한다', () async {
      // Firestore 쓰기는 오프라인에서 실패하지 않고 연결될 때까지 끝나지 않는다
      when(
        () => mockUserDs.recordLogin(
          any(),
          authProviders: any(named: 'authProviders'),
        ),
      ).thenAnswer((_) => Completer<void>().future);

      final result = await repository
          .fetchOrCreateUser(authInfo)
          .timeout(const Duration(seconds: 1));

      expect(expectRight(result).id, 'user-123');
      verify(
        () => mockUserDs.recordLogin('user-123', authProviders: ['google.com']),
      ).called(1);
    });

    test('로그인 기록 저장이 실패해도 사용자를 반환한다', () async {
      when(
        () => mockUserDs.recordLogin(
          any(),
          authProviders: any(named: 'authProviders'),
        ),
      ).thenAnswer((_) async => throw Exception('저장 실패'));

      final result = await repository.fetchOrCreateUser(authInfo);

      expect(expectRight(result).id, 'user-123');
    });
  });

  group('fetchOrCreateUser - 신규 사용자', () {
    setUpAll(
      () => registerFallbackValue(const UserModel(id: '', email: '', name: '')),
    );

    setUp(() {
      when(() => mockUserDs.getUser(any())).thenAnswer((_) async => null);
      when(() => mockUserDs.createUser(any())).thenAnswer((_) async {});
    });

    Future<SocialProvider?> signUpWith(List<String> authProviders) async {
      final result = await repository.fetchOrCreateUser(
        AuthInfo(
          uid: 'user-123',
          email: null,
          displayName: null,
          authProviders: authProviders,
        ),
      );
      final created =
          verify(() => mockUserDs.createUser(captureAny())).captured.single
              as UserModel;
      final user = expectRight(result);
      expect(created.toEntity().signUpProvider, user.signUpProvider);
      return user.signUpProvider;
    }

    test('가입할 때 쓴 소셜 계정을 남긴다', () async {
      expect(await signUpWith(['apple.com']), SocialProvider.apple);
    });

    // 계정 삭제가 Auth 계정을 지우기 전에 멈추면 연동된 채로 새 사용자가 된다
    test('이미 여러 소셜 계정이 연동되어 있으면 가입 수단을 모르는 것으로 둔다', () async {
      expect(await signUpWith(['google.com', 'apple.com']), isNull);
    });
  });

  group('updateStoreInfo', () {
    test('color는 대문자 JSON 값(예: GREEN)으로 저장된다', () async {
      Map<String, dynamic>? capturedData;
      when(() => mockUserDs.updateStoreInfo(any(), any(), any()))
          .thenAnswer((invocation) async {
            capturedData =
                invocation.positionalArguments[2] as Map<String, dynamic>;
          });

      final result = await repository.updateStoreInfo(
        uid: 'user-123',
        storeId: 'store-123',
        color: StoreColor.green,
      );

      expectRight(result);
      expect(capturedData?['color'], 'GREEN');
    });

    test('넘긴 값만 바꾼다 — 메모만 넘기면 색상은 쓰지 않는다', () async {
      Map<String, dynamic>? capturedData;
      when(() => mockUserDs.updateStoreInfo(any(), any(), any()))
          .thenAnswer((invocation) async {
            capturedData =
                invocation.positionalArguments[2] as Map<String, dynamic>;
          });

      final result = await repository.updateStoreInfo(
        uid: 'user-123',
        storeId: 'store-123',
        memo: '주차 2대',
      );

      expectRight(result);
      expect(capturedData, {'memo': '주차 2대'});
    });
  });

  group('markAccountDeleted', () {
    test('받은 닉네임을 남기도록 DataSource를 호출한다', () async {
      when(
        () => mockUserDs.markAccountDeleted(
          any(),
          nickname: any(named: 'nickname'),
        ),
      ).thenAnswer((_) async {});

      final result = await repository.markAccountDeleted(
        'user-123',
        nickname: '닉네임',
      );

      expectRight(result);
      verify(() => mockUserDs.markAccountDeleted('user-123', nickname: '닉네임'))
          .called(1);
    });

    test('DataSource 실패 시 left를 반환한다', () async {
      when(
        () => mockUserDs.markAccountDeleted(
          any(),
          nickname: any(named: 'nickname'),
        ),
      ).thenThrow(Exception('계정 삭제 실패'));

      final result = await repository.markAccountDeleted(
        'user-123',
        nickname: '닉네임',
      );

      expectLeft(result);
    });
  });
}
