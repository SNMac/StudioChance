// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserModel _$UserModelFromJson(Map<String, dynamic> json) => _UserModel(
  id: json['id'] as String,
  email: json['email'] as String,
  name: json['name'] as String,
  nickname: json['nickname'] as String?,
  authProviders:
      (json['authProviders'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  signUpProvider: json['signUpProvider'] as String?,
  storeById:
      (json['storeById'] as Map<String, dynamic>?)?.map(
        (k, e) =>
            MapEntry(k, UserStoreInfoModel.fromJson(e as Map<String, dynamic>)),
      ) ??
      const {},
  termsConsent: json['termsConsent'] == null
      ? null
      : ConsentModel.fromJson(json['termsConsent'] as Map<String, dynamic>),
  screenshotConsent: json['screenshotConsent'] == null
      ? null
      : ConsentModel.fromJson(
          json['screenshotConsent'] as Map<String, dynamic>,
        ),
  usageDataConsent: json['usageDataConsent'] == null
      ? null
      : ConsentModel.fromJson(json['usageDataConsent'] as Map<String, dynamic>),
  analyticsInstanceIds:
      (json['analyticsInstanceIds'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
);

Map<String, dynamic> _$UserModelToJson(_UserModel instance) =>
    <String, dynamic>{
      'email': instance.email,
      'name': instance.name,
      'nickname': instance.nickname,
      'authProviders': instance.authProviders,
      'signUpProvider': instance.signUpProvider,
      'storeById': instance.storeById.map((k, e) => MapEntry(k, e.toJson())),
      'termsConsent': instance.termsConsent?.toJson(),
      'screenshotConsent': instance.screenshotConsent?.toJson(),
      'usageDataConsent': instance.usageDataConsent?.toJson(),
      'analyticsInstanceIds': instance.analyticsInstanceIds,
    };
