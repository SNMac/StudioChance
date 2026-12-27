// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$User {

 String get id; String get name; String get email; String? get nickname; List<String> get authProviders; List<UserStoreInfo> get storeInfos;/// 가입할 때 쓴 소셜 계정. 연동을 해제할 수 없다. 알 수 없으면 null
 SocialProvider? get signUpProvider;/// 삭제된 계정. 닉네임만 남아 있으며 화면에서는 "닉네임 (삭제된 계정)"으로 구분한다
 bool get isDeleted;/// 동의한 안내문의 버전. 동의하지 않았거나 철회한 항목은 없다.
/// 동의 여부는 [hasAgreedTo]로 본다
 Map<ConsentType, int> get agreedNoticeVersions;
/// Create a copy of User
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserCopyWith<User> get copyWith => _$UserCopyWithImpl<User>(this as User, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as User;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is User&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.email, _this.email) || other.email == _this.email)&&(identical(other.nickname, _this.nickname) || other.nickname == _this.nickname)&&const DeepCollectionEquality().equals(other.authProviders, _this.authProviders)&&const DeepCollectionEquality().equals(other.storeInfos, _this.storeInfos)&&(identical(other.signUpProvider, _this.signUpProvider) || other.signUpProvider == _this.signUpProvider)&&(identical(other.isDeleted, _this.isDeleted) || other.isDeleted == _this.isDeleted)&&const DeepCollectionEquality().equals(other.agreedNoticeVersions, _this.agreedNoticeVersions));
}


@override
int get hashCode {
  final _this = this as User;
  return Object.hash(runtimeType,_this.id,_this.name,_this.email,_this.nickname,const DeepCollectionEquality().hash(_this.authProviders),const DeepCollectionEquality().hash(_this.storeInfos),_this.signUpProvider,_this.isDeleted,const DeepCollectionEquality().hash(_this.agreedNoticeVersions));
}

@override
String toString() {
  final _this = this as User;
  return 'User(id: ${_this.id}, name: ${_this.name}, email: ${_this.email}, nickname: ${_this.nickname}, authProviders: ${_this.authProviders}, storeInfos: ${_this.storeInfos}, signUpProvider: ${_this.signUpProvider}, isDeleted: ${_this.isDeleted}, agreedNoticeVersions: ${_this.agreedNoticeVersions})';
}


}

/// @nodoc
abstract mixin class $UserCopyWith<$Res>  {
  factory $UserCopyWith(User value, $Res Function(User) _then) = _$UserCopyWithImpl;
@useResult
$Res call({
 String id, String name, String email, String? nickname, List<String> authProviders, List<UserStoreInfo> storeInfos, SocialProvider? signUpProvider, bool isDeleted, Map<ConsentType, int> agreedNoticeVersions
});




}
/// @nodoc
class _$UserCopyWithImpl<$Res>
    implements $UserCopyWith<$Res> {
  _$UserCopyWithImpl(this._self, this._then);

  final User _self;
  final $Res Function(User) _then;

/// Create a copy of User
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? email = null,Object? nickname = freezed,Object? authProviders = null,Object? storeInfos = null,Object? signUpProvider = freezed,Object? isDeleted = null,Object? agreedNoticeVersions = null,}) {
  return _then(User(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,nickname: freezed == nickname ? _self.nickname : nickname // ignore: cast_nullable_to_non_nullable
as String?,authProviders: null == authProviders ? _self.authProviders : authProviders // ignore: cast_nullable_to_non_nullable
as List<String>,storeInfos: null == storeInfos ? _self.storeInfos : storeInfos // ignore: cast_nullable_to_non_nullable
as List<UserStoreInfo>,signUpProvider: freezed == signUpProvider ? _self.signUpProvider : signUpProvider // ignore: cast_nullable_to_non_nullable
as SocialProvider?,isDeleted: null == isDeleted ? _self.isDeleted : isDeleted // ignore: cast_nullable_to_non_nullable
as bool,agreedNoticeVersions: null == agreedNoticeVersions ? _self.agreedNoticeVersions : agreedNoticeVersions // ignore: cast_nullable_to_non_nullable
as Map<ConsentType, int>,
  ));
}

}


/// Adds pattern-matching-related methods to [User].
extension UserPatterns on User {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _User value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _User() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _User value)  $default,){
final _that = this;
switch (_that) {
case _User():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _User value)?  $default,){
final _that = this;
switch (_that) {
case _User() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String email,  String? nickname,  List<String> authProviders,  List<UserStoreInfo> storeInfos,  SocialProvider? signUpProvider,  bool isDeleted,  Map<ConsentType, int> agreedNoticeVersions)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _User() when $default != null:
return $default(_that.id,_that.name,_that.email,_that.nickname,_that.authProviders,_that.storeInfos,_that.signUpProvider,_that.isDeleted,_that.agreedNoticeVersions);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String email,  String? nickname,  List<String> authProviders,  List<UserStoreInfo> storeInfos,  SocialProvider? signUpProvider,  bool isDeleted,  Map<ConsentType, int> agreedNoticeVersions)  $default,) {final _that = this;
switch (_that) {
case _User():
return $default(_that.id,_that.name,_that.email,_that.nickname,_that.authProviders,_that.storeInfos,_that.signUpProvider,_that.isDeleted,_that.agreedNoticeVersions);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String email,  String? nickname,  List<String> authProviders,  List<UserStoreInfo> storeInfos,  SocialProvider? signUpProvider,  bool isDeleted,  Map<ConsentType, int> agreedNoticeVersions)?  $default,) {final _that = this;
switch (_that) {
case _User() when $default != null:
return $default(_that.id,_that.name,_that.email,_that.nickname,_that.authProviders,_that.storeInfos,_that.signUpProvider,_that.isDeleted,_that.agreedNoticeVersions);case _:
  return null;

}
}

}

/// @nodoc


class _User extends User {
  const _User({required this.id, required this.name, required this.email, required this.nickname, required  List<String> authProviders, required  List<UserStoreInfo> storeInfos, this.signUpProvider, this.isDeleted = false,  Map<ConsentType, int> agreedNoticeVersions = const {}}): _authProviders = authProviders,_storeInfos = storeInfos,_agreedNoticeVersions = agreedNoticeVersions,super._();
  

@override final  String id;
@override final  String name;
@override final  String email;
@override final  String? nickname;
 final  List<String> _authProviders;
@override List<String> get authProviders {
  if (_authProviders is EqualUnmodifiableListView) return _authProviders;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_authProviders);
}

 final  List<UserStoreInfo> _storeInfos;
@override List<UserStoreInfo> get storeInfos {
  if (_storeInfos is EqualUnmodifiableListView) return _storeInfos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_storeInfos);
}

/// 가입할 때 쓴 소셜 계정. 연동을 해제할 수 없다. 알 수 없으면 null
@override final  SocialProvider? signUpProvider;
/// 삭제된 계정. 닉네임만 남아 있으며 화면에서는 "닉네임 (삭제된 계정)"으로 구분한다
@override@JsonKey() final  bool isDeleted;
/// 동의한 안내문의 버전. 동의하지 않았거나 철회한 항목은 없다.
/// 동의 여부는 [hasAgreedTo]로 본다
 final  Map<ConsentType, int> _agreedNoticeVersions;
/// 동의한 안내문의 버전. 동의하지 않았거나 철회한 항목은 없다.
/// 동의 여부는 [hasAgreedTo]로 본다
@override@JsonKey() Map<ConsentType, int> get agreedNoticeVersions {
  if (_agreedNoticeVersions is EqualUnmodifiableMapView) return _agreedNoticeVersions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_agreedNoticeVersions);
}


/// Create a copy of User
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserCopyWith<_User> get copyWith => __$UserCopyWithImpl<_User>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _User&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.email, email) || other.email == email)&&(identical(other.nickname, nickname) || other.nickname == nickname)&&const DeepCollectionEquality().equals(other.authProviders, _authProviders)&&const DeepCollectionEquality().equals(other.storeInfos, _storeInfos)&&(identical(other.signUpProvider, signUpProvider) || other.signUpProvider == signUpProvider)&&(identical(other.isDeleted, isDeleted) || other.isDeleted == isDeleted)&&const DeepCollectionEquality().equals(other.agreedNoticeVersions, _agreedNoticeVersions));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,email,nickname,const DeepCollectionEquality().hash(_authProviders),const DeepCollectionEquality().hash(_storeInfos),signUpProvider,isDeleted,const DeepCollectionEquality().hash(_agreedNoticeVersions));
}

@override
String toString() {
    return 'User(id: $id, name: $name, email: $email, nickname: $nickname, authProviders: $authProviders, storeInfos: $storeInfos, signUpProvider: $signUpProvider, isDeleted: $isDeleted, agreedNoticeVersions: $agreedNoticeVersions)';
}


}

/// @nodoc
abstract mixin class _$UserCopyWith<$Res> implements $UserCopyWith<$Res> {
  factory _$UserCopyWith(_User value, $Res Function(_User) _then) = __$UserCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String email, String? nickname, List<String> authProviders, List<UserStoreInfo> storeInfos, SocialProvider? signUpProvider, bool isDeleted, Map<ConsentType, int> agreedNoticeVersions
});




}
/// @nodoc
class __$UserCopyWithImpl<$Res>
    implements _$UserCopyWith<$Res> {
  __$UserCopyWithImpl(this._self, this._then);

  final _User _self;
  final $Res Function(_User) _then;

/// Create a copy of User
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? email = null,Object? nickname = freezed,Object? authProviders = null,Object? storeInfos = null,Object? signUpProvider = freezed,Object? isDeleted = null,Object? agreedNoticeVersions = null,}) {
  return _then(_User(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,nickname: freezed == nickname ? _self.nickname : nickname // ignore: cast_nullable_to_non_nullable
as String?,authProviders: null == authProviders ? _self._authProviders : authProviders // ignore: cast_nullable_to_non_nullable
as List<String>,storeInfos: null == storeInfos ? _self._storeInfos : storeInfos // ignore: cast_nullable_to_non_nullable
as List<UserStoreInfo>,signUpProvider: freezed == signUpProvider ? _self.signUpProvider : signUpProvider // ignore: cast_nullable_to_non_nullable
as SocialProvider?,isDeleted: null == isDeleted ? _self.isDeleted : isDeleted // ignore: cast_nullable_to_non_nullable
as bool,agreedNoticeVersions: null == agreedNoticeVersions ? _self._agreedNoticeVersions : agreedNoticeVersions // ignore: cast_nullable_to_non_nullable
as Map<ConsentType, int>,
  ));
}


}

// dart format on
