import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:studio_chance/common/enums/consent_type.dart';

part 'account_consent.freezed.dart';

/// 계정에 저장된 동의와 그 동의로 사용 데이터를 모으는 기기들 (ADR-0010)
@freezed
abstract class AccountConsent with _$AccountConsent {
  const AccountConsent._();

  const factory AccountConsent({
    /// `User.agreedNoticeVersions`와 같다
    @Default({}) Map<ConsentType, int> agreedNoticeVersions,

    /// 사용 데이터를 모으는 기기들의 앱 설치 ID. 동의를 철회하면 비워진다
    @Default([]) List<String> analyticsInstanceIds,
  }) = _AccountConsent;

  bool hasAgreedTo(ConsentType type) =>
      type.isCurrentAgreement(agreedNoticeVersions[type]);
}
