import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/data/models/consent_model.dart';
import 'package:studio_chance/data/models/user_store_info_model.dart';
import 'package:studio_chance/domain/entities/user.dart';

part 'user_model.freezed.dart';
part 'user_model.g.dart';

@freezed
abstract class UserModel with _$UserModel {
  const UserModel._();

  const factory UserModel({
    @JsonKey(includeToJson: false) required String id,
    required String email,
    required String name,
    String? nickname,
    @Default([]) List<String> authProviders,

    /// 가입할 때 쓴 제공자 ID. 계정을 만들 때만 저장한다. [authProviders]는 로그인할 때마다
    /// 바뀌어 나중에는 알아낼 수 없다
    String? signUpProvider,
    @Default({}) Map<String, UserStoreInfoModel> storeById,
    ConsentModel? termsConsent,
    ConsentModel? screenshotConsent,
    ConsentModel? usageDataConsent,
    @Default([]) List<String> analyticsInstanceIds,

    /// 문서의 `deletedAt`에서 정해지므로 JSON으로 읽고 쓰지 않는다 ([UserModel.deleted])
    @JsonKey(includeFromJson: false, includeToJson: false)
    @Default(false)
    bool isDeleted,
  }) = _UserModel;

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);

  /// 다른 사람도 읽을 수 있는 정보만 담긴 사용자 (ADR-0009)
  factory UserModel.profile({
    required String id,
    String? nickname,
    bool isDeleted = false,
  }) => UserModel(
    id: id,
    email: '',
    name: '',
    nickname: nickname,
    isDeleted: isDeleted,
  );

  /// 삭제된 계정. 문서에는 닉네임만 남는다 (ADR-0005)
  /// - 문서 자체가 없을 때도 쓴다 (닉네임 null)
  factory UserModel.deleted({required String id, String? nickname}) =>
      UserModel.profile(id: id, nickname: nickname, isDeleted: true);

  /// 로그인한 사용자가 서로 읽는 `users/{uid}` 문서. 개인정보를 넣지 않는다 (ADR-0009)
  Map<String, dynamic> toProfileJson() => {'nickname': nickname};

  /// 본인만 읽는 `users/{uid}/private/account` 문서 (ADR-0009)
  /// - 동의는 가입한 뒤에 따로 저장하므로 넣지 않는다
  Map<String, dynamic> toAccountJson() => {
    'email': email,
    'name': name,
    'authProviders': authProviders,
    'signUpProvider': ?signUpProvider,
  };

  factory UserModel.fromEntity(User entity) {
    return UserModel(
      id: entity.id,
      email: entity.email,
      name: entity.name,
      nickname: entity.nickname,
      authProviders: entity.authProviders,
      signUpProvider: entity.signUpProvider?.id,
      storeById: {
        for (var info in entity.storeInfos)
          info.id: UserStoreInfoModel.fromEntity(info),
      },
      isDeleted: entity.isDeleted,
    );
  }

  User toEntity() {
    return User(
      id: id,
      name: name,
      email: email,
      nickname: nickname,
      authProviders: authProviders,
      signUpProvider: SocialProvider.fromIds([?signUpProvider]).firstOrNull,
      storeInfos: storeById.entries
          .map((entry) => entry.value.toEntity(storeId: entry.key))
          .toList(),
      isDeleted: isDeleted,
      agreedNoticeVersions: {
        for (final type in ConsentType.values)
          type: ?switch (type) {
            ConsentType.terms => termsConsent,
            ConsentType.screenshot => screenshotConsent,
            ConsentType.usageData => usageDataConsent,
          }?.version,
      },
    );
  }
}
