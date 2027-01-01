import 'package:flutter_test/flutter_test.dart';
import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/domain/entities/user.dart';

import '../../helpers/fake_entities.dart';

void main() {
  group('점포별 정보 조회', () {
    test('소속 점포면 그 점포의 정보와 역할을 돌려준다', () {
      expect(fakeUser.storeInfoOf('store-123')?.name, '테스트 점포');
      expect(fakeUser.roleIn('store-123'), UserRole.admin);
    });

    test('소속되지 않은 점포면 null을 돌려준다', () {
      expect(fakeUser.storeInfoOf('other-store'), isNull);
      expect(fakeUser.roleIn('other-store'), isNull);
    });
  });

  group('승인 대기 점포', () {
    final applicant = fakeUser.copyWith(
      storeInfos: [
        ...fakeUser.storeInfos,
        fakeUser.storeInfos.first.copyWith(
          id: 'store-pending',
          role: UserRole.staff,
          isPending: true,
        ),
      ],
    );

    test('아직 멤버가 아니므로 역할이 없는 것으로 본다', () {
      // 표시용 정보(별칭·색상)는 그대로 조회된다
      expect(applicant.storeInfoOf('store-pending'), isNotNull);
      expect(applicant.roleIn('store-pending'), isNull);
    });

    test('멤버 점포 목록에서 빠진다', () {
      expect(applicant.memberStoreInfos.map((info) => info.id), ['store-123']);
    });

    // select가 매번 바뀐 값으로 보면 사용자 정보가 다시 불릴 때마다 불필요하게
    // 다시 그린다 (storeInfos처럼 같은 사용자 객체면 같은 값이어야 한다)
    test('같은 사용자에게서 꺼낸 멤버 점포 목록은 서로 같다', () {
      expect(applicant.memberStoreInfos == applicant.memberStoreInfos, isTrue);
    });
  });

  group('동의', () {
    const type = ConsentType.screenshot;

    test('기록이 없으면 동의하지 않은 것으로 본다', () {
      expect(fakeUser.hasAgreedTo(type), isFalse);
    });

    test('지금 안내문에 동의했을 때만 동의한 것으로 본다', () {
      User agreedTo(int version) =>
          fakeUser.copyWith(agreedNoticeVersions: {type: version});

      expect(agreedTo(type.noticeVersion).hasAgreedTo(type), isTrue);
      expect(agreedTo(type.noticeVersion - 1).hasAgreedTo(type), isFalse);
    });

    test('다른 동의는 서로 영향을 주지 않는다', () {
      final user = fakeUser.copyWith(
        agreedNoticeVersions: {type: type.noticeVersion},
      );

      expect(user.hasAgreedTo(ConsentType.usageData), isFalse);
    });

    // 업데이트하지 않은 기기가 옛 약관에 다시 동의받으면, 두 기기가 번갈아 계속 묻는다
    test('앱보다 새로운 이용약관에 한 동의는 동의한 것으로 본다', () {
      final user = fakeUser.copyWith(
        agreedNoticeVersions: {
          ConsentType.terms: ConsentType.terms.noticeVersion + 1,
        },
      );

      expect(user.hasAgreedTo(ConsentType.terms), isTrue);
    });
  });

  group('앱을 쓰기 전에 다시 물을 동의', () {
    Set<ConsentType> consentsToRenew(Map<ConsentType, int> agreed) =>
        fakeUser.copyWith(agreedNoticeVersions: agreed).consentsToRenew;

    final terms = ConsentType.terms.noticeVersion;
    final usageData = ConsentType.usageData.noticeVersion;

    test('이용약관에 동의한 기록이 없거나 그 뒤 약관이 바뀌었으면 이용약관을 묻는다', () {
      expect(consentsToRenew({}), {ConsentType.terms});
      expect(consentsToRenew({ConsentType.terms: terms - 1}), {
        ConsentType.terms,
      });
    });

    test('지금 이용약관에 동의했고 선택 동의는 한 적이 없으면 묻지 않는다', () {
      expect(consentsToRenew({ConsentType.terms: terms}), isEmpty);
    });

    test('사용 데이터 안내문이 바뀌면 동의했던 사람에게만 다시 묻는다', () {
      expect(
        consentsToRenew({
          ConsentType.terms: terms,
          ConsentType.usageData: usageData - 1,
        }),
        {ConsentType.usageData},
      );
      expect(
        consentsToRenew({
          ConsentType.terms: terms,
          ConsentType.usageData: usageData,
        }),
        isEmpty,
      );
    });

    test('스크린샷 전송 동의는 스크린샷을 보낼 때 받으므로 묻지 않는다', () {
      expect(
        consentsToRenew({
          ConsentType.terms: terms,
          ConsentType.screenshot: ConsentType.screenshot.noticeVersion - 1,
        }),
        isEmpty,
      );
    });
  });

  group('displayName', () {
    test('닉네임이 있으면 닉네임을 쓴다', () {
      expect(fakeUser.displayName, '닉네임');
    });

    test('닉네임이 없으면(가입 직후) 소셜 계정 이름을 쓴다', () {
      expect(fakeUser.copyWith(nickname: null).displayName, '테스트 유저');
    });
  });

  group('삭제 예정 점포', () {
    final now = DateTime(2026, 10, 29, 12);
    final scheduled = fakeUser.storeInfos.first.copyWith(
      deletedAt: now.subtract(const Duration(days: 3)),
    );
    final expired = fakeUser.storeInfos.first.copyWith(
      id: 'store-expired',
      deletedAt: now.subtract(const Duration(days: 7)),
    );

    test('기한이 지난 점포만 뺀다', () {
      final user = fakeUser.copyWith(storeInfos: [scheduled, expired]);

      expect(user.withoutExpiredStores(now).storeInfos.map((info) => info.id), [
        scheduled.id,
      ]);
    });

    test('관리자라도 삭제 예정 점포는 관리할 수 없다', () {
      expect(fakeUser.storeInfos.first.canManageStore, isTrue);
      expect(scheduled.canManageStore, isFalse);
      expect(scheduled.canWriteReservations, isFalse);
    });
  });
}
