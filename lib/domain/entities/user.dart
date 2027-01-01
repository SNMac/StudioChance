import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';

part 'user.freezed.dart';

/// [User.memberStoreInfos]를 사용자 객체마다 한 번만 만들기 위한 캐시.
/// User는 불변이라 같은 객체의 결과는 바뀌지 않고, 객체가 사라지면 함께 사라진다.
final _memberStoreInfosCache = Expando<List<UserStoreInfo>>();

@freezed
abstract class User with _$User {
  const User._();

  const factory User({
    required String id,
    required String name,
    required String email,
    required String? nickname,
    required List<String> authProviders,
    required List<UserStoreInfo> storeInfos,

    /// 가입할 때 쓴 소셜 계정. 연동을 해제할 수 없다. 알 수 없으면 null
    SocialProvider? signUpProvider,

    /// 삭제된 계정. 닉네임만 남아 있으며 화면에서는 [displayName]으로 구분한다
    @Default(false) bool isDeleted,

    /// 동의한 안내문의 버전. 동의하지 않았거나 철회한 항목은 없다.
    /// 동의 여부는 [hasAgreedTo]로 본다
    @Default({}) Map<ConsentType, int> agreedNoticeVersions,
  }) = _User;

  bool get isNewUser => nickname == null;

  /// 지금 안내문에 동의했는지. 이전 안내문에 한 동의는 동의하지 않은 것으로 본다 (ADR-0010)
  bool hasAgreedTo(ConsentType type) =>
      type.isCurrentAgreement(agreedNoticeVersions[type]);

  /// 앱을 계속 쓰기 전에 다시 물을 동의 (ADR-0011)
  /// - 이용약관: 지금 약관에 동의하지 않았으면 묻는다
  /// - 사용 데이터 수집: 이전 안내문에 동의했던 사람에게만 묻는다. 거절은 저장하지 않으므로
  ///   모두에게 물으면 거절한 사람에게 앱을 열 때마다 묻게 된다
  /// - 스크린샷 전송은 스크린샷을 보낼 때 묻는다
  Set<ConsentType> get consentsToRenew {
    final usageDataVersion = agreedNoticeVersions[ConsentType.usageData];
    return {
      if (!hasAgreedTo(ConsentType.terms)) ConsentType.terms,
      if (usageDataVersion != null &&
          usageDataVersion < ConsentType.usageData.noticeVersion)
        ConsentType.usageData,
    };
  }

  /// 다른 사람에게 보이는 이름. 닉네임이 없으면(가입 직후) 소셜 계정 이름을 쓴다
  /// - 삭제된 계정이면 그렇다고 알린다. 닉네임도 남아 있지 않을 수 있다
  String get displayName {
    if (!isDeleted) return nickname ?? name;
    return nickname == null ? '삭제된 계정' : '$nickname (삭제된 계정)';
  }

  /// 승인된(멤버인) 점포만. 승인 대기 점포는 Rules가 점포·예약 읽기를 거부하므로
  /// 예약 조회·필터·예약 생성처럼 점포 데이터를 읽는 곳은 이 목록을 쓴다.
  ///
  /// 같은 사용자 객체에서는 같은 목록 인스턴스를 돌려준다. 매번 새 리스트를 만들면
  /// `select`가 사용자 정보를 다시 불러오는 동안(로딩 상태)에도 값이 바뀐 것으로 보고
  /// 화면을 다시 그린다 (storeInfos도 같은 객체면 같은 리스트다).
  List<UserStoreInfo> get memberStoreInfos => _memberStoreInfosCache[this] ??=
      List.unmodifiable(storeInfos.where((info) => !info.isPending));

  /// 기한이 지난 삭제 예정 점포를 뺀 사용자. TTL이 점포를 지우고 `cascadeStoreDelete`가
  /// 항목을 지울 때까지(최대 이틀) 남아 있는 점포를 목록에서 감춘다 (ADR-0007)
  /// - [now]는 서버 시각으로 보정한 시각이어야 한다. 기한은 서버 시각 기준이다
  User withoutExpiredStores(DateTime now) => copyWith(
    storeInfos: storeInfos
        .where((info) => !info.isDeletionDeadlinePassedAt(now))
        .toList(),
  );

  /// [storeId] 점포에서의 내 정보(점포 이름·별명·역할·색상·메모). 소속되지 않았으면 null
  UserStoreInfo? storeInfoOf(String storeId) =>
      storeInfos.where((info) => info.id == storeId).firstOrNull;

  /// [exceptStoreId]가 아닌 내 점포(승인 대기 포함) 중 화면 이름이 [name]인 점포가 있는지.
  /// 앞뒤 공백은 무시한다. 같으면 필터·예약 점포 선택에서 두 점포를 구분할 수 없다
  bool hasOtherStoreDisplayedAs(String name, {required String exceptStoreId}) {
    final trimmed = name.trim();
    return storeInfos.any(
      (info) => info.id != exceptStoreId && info.displayName.trim() == trimmed,
    );
  }

  /// [storeId] 점포에서의 내 역할. 소속되지 않았거나 승인 대기 중이면 null
  ///
  /// 승인 대기 점포의 role은 신청한 역할일 뿐 권한이 아니다.
  UserRole? roleIn(String storeId) {
    final info = storeInfoOf(storeId);
    return info == null || info.isPending ? null : info.role;
  }
}
