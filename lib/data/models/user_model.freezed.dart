// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UserModel {

@JsonKey(includeToJson: false) String get id; String get email; String get name; String? get nickname; List<String> get authProviders;/// 가입할 때 쓴 제공자 ID. 계정을 만들 때만 저장한다. [authProviders]는 로그인할 때마다
/// 바뀌어 나중에는 알아낼 수 없다
 String? get signUpProvider; Map<String, UserStoreInfoModel> get storeById; ConsentModel? get termsConsent; ConsentModel? get screenshotConsent; ConsentModel? get usageDataConsent; List<String> get analyticsInstanceIds;/// 문서의 `deletedAt`에서 정해지므로 JSON으로 읽고 쓰지 않는다 ([UserModel.deleted])
@JsonKey(includeFromJson: false, includeToJson: false) bool get isDeleted;
/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserModelCopyWith<UserModel> get copyWith => _$UserModelCopyWithImpl<UserModel>(this as UserModel, _$identity);

  /// Serializes this UserModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as UserModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.email, _this.email) || other.email == _this.email)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.nickname, _this.nickname) || other.nickname == _this.nickname)&&const DeepCollectionEquality().equals(other.authProviders, _this.authProviders)&&(identical(other.signUpProvider, _this.signUpProvider) || other.signUpProvider == _this.signUpProvider)&&const DeepCollectionEquality().equals(other.storeById, _this.storeById)&&(identical(other.termsConsent, _this.termsConsent) || other.termsConsent == _this.termsConsent)&&(identical(other.screenshotConsent, _this.screenshotConsent) || other.screenshotConsent == _this.screenshotConsent)&&(identical(other.usageDataConsent, _this.usageDataConsent) || other.usageDataConsent == _this.usageDataConsent)&&const DeepCollectionEquality().equals(other.analyticsInstanceIds, _this.analyticsInstanceIds)&&(identical(other.isDeleted, _this.isDeleted) || other.isDeleted == _this.isDeleted));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as UserModel;
  return Object.hash(runtimeType,_this.id,_this.email,_this.name,_this.nickname,const DeepCollectionEquality().hash(_this.authProviders),_this.signUpProvider,const DeepCollectionEquality().hash(_this.storeById),_this.termsConsent,_this.screenshotConsent,_this.usageDataConsent,const DeepCollectionEquality().hash(_this.analyticsInstanceIds),_this.isDeleted);
}

@override
String toString() {
  final _this = this as UserModel;
  return 'UserModel(id: ${_this.id}, email: ${_this.email}, name: ${_this.name}, nickname: ${_this.nickname}, authProviders: ${_this.authProviders}, signUpProvider: ${_this.signUpProvider}, storeById: ${_this.storeById}, termsConsent: ${_this.termsConsent}, screenshotConsent: ${_this.screenshotConsent}, usageDataConsent: ${_this.usageDataConsent}, analyticsInstanceIds: ${_this.analyticsInstanceIds}, isDeleted: ${_this.isDeleted})';
}


}

/// @nodoc
abstract mixin class $UserModelCopyWith<$Res>  {
  factory $UserModelCopyWith(UserModel value, $Res Function(UserModel) _then) = _$UserModelCopyWithImpl;
@useResult
$Res call({
@JsonKey(includeToJson: false) String id, String email, String name, String? nickname, List<String> authProviders, String? signUpProvider, Map<String, UserStoreInfoModel> storeById, ConsentModel? termsConsent, ConsentModel? screenshotConsent, ConsentModel? usageDataConsent, List<String> analyticsInstanceIds,@JsonKey(includeFromJson: false, includeToJson: false) bool isDeleted
});


$ConsentModelCopyWith<$Res>? get termsConsent;$ConsentModelCopyWith<$Res>? get screenshotConsent;$ConsentModelCopyWith<$Res>? get usageDataConsent;

}
/// @nodoc
class _$UserModelCopyWithImpl<$Res>
    implements $UserModelCopyWith<$Res> {
  _$UserModelCopyWithImpl(this._self, this._then);

  final UserModel _self;
  final $Res Function(UserModel) _then;

/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? email = null,Object? name = null,Object? nickname = freezed,Object? authProviders = null,Object? signUpProvider = freezed,Object? storeById = null,Object? termsConsent = freezed,Object? screenshotConsent = freezed,Object? usageDataConsent = freezed,Object? analyticsInstanceIds = null,Object? isDeleted = null,}) {
  return _then(UserModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,nickname: freezed == nickname ? _self.nickname : nickname // ignore: cast_nullable_to_non_nullable
as String?,authProviders: null == authProviders ? _self.authProviders : authProviders // ignore: cast_nullable_to_non_nullable
as List<String>,signUpProvider: freezed == signUpProvider ? _self.signUpProvider : signUpProvider // ignore: cast_nullable_to_non_nullable
as String?,storeById: null == storeById ? _self.storeById : storeById // ignore: cast_nullable_to_non_nullable
as Map<String, UserStoreInfoModel>,termsConsent: freezed == termsConsent ? _self.termsConsent : termsConsent // ignore: cast_nullable_to_non_nullable
as ConsentModel?,screenshotConsent: freezed == screenshotConsent ? _self.screenshotConsent : screenshotConsent // ignore: cast_nullable_to_non_nullable
as ConsentModel?,usageDataConsent: freezed == usageDataConsent ? _self.usageDataConsent : usageDataConsent // ignore: cast_nullable_to_non_nullable
as ConsentModel?,analyticsInstanceIds: null == analyticsInstanceIds ? _self.analyticsInstanceIds : analyticsInstanceIds // ignore: cast_nullable_to_non_nullable
as List<String>,isDeleted: null == isDeleted ? _self.isDeleted : isDeleted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentModelCopyWith<$Res>? get termsConsent {
    if (_self.termsConsent == null) {
    return null;
  }

  return $ConsentModelCopyWith<$Res>(_self.termsConsent!, (value) {
    return _then(_self.copyWith(termsConsent: value));
  });
}/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentModelCopyWith<$Res>? get screenshotConsent {
    if (_self.screenshotConsent == null) {
    return null;
  }

  return $ConsentModelCopyWith<$Res>(_self.screenshotConsent!, (value) {
    return _then(_self.copyWith(screenshotConsent: value));
  });
}/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentModelCopyWith<$Res>? get usageDataConsent {
    if (_self.usageDataConsent == null) {
    return null;
  }

  return $ConsentModelCopyWith<$Res>(_self.usageDataConsent!, (value) {
    return _then(_self.copyWith(usageDataConsent: value));
  });
}
}


/// Adds pattern-matching-related methods to [UserModel].
extension UserModelPatterns on UserModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserModel value)  $default,){
final _that = this;
switch (_that) {
case _UserModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserModel value)?  $default,){
final _that = this;
switch (_that) {
case _UserModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  String id,  String email,  String name,  String? nickname,  List<String> authProviders,  String? signUpProvider,  Map<String, UserStoreInfoModel> storeById,  ConsentModel? termsConsent,  ConsentModel? screenshotConsent,  ConsentModel? usageDataConsent,  List<String> analyticsInstanceIds, @JsonKey(includeFromJson: false, includeToJson: false)  bool isDeleted)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserModel() when $default != null:
return $default(_that.id,_that.email,_that.name,_that.nickname,_that.authProviders,_that.signUpProvider,_that.storeById,_that.termsConsent,_that.screenshotConsent,_that.usageDataConsent,_that.analyticsInstanceIds,_that.isDeleted);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  String id,  String email,  String name,  String? nickname,  List<String> authProviders,  String? signUpProvider,  Map<String, UserStoreInfoModel> storeById,  ConsentModel? termsConsent,  ConsentModel? screenshotConsent,  ConsentModel? usageDataConsent,  List<String> analyticsInstanceIds, @JsonKey(includeFromJson: false, includeToJson: false)  bool isDeleted)  $default,) {final _that = this;
switch (_that) {
case _UserModel():
return $default(_that.id,_that.email,_that.name,_that.nickname,_that.authProviders,_that.signUpProvider,_that.storeById,_that.termsConsent,_that.screenshotConsent,_that.usageDataConsent,_that.analyticsInstanceIds,_that.isDeleted);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(includeToJson: false)  String id,  String email,  String name,  String? nickname,  List<String> authProviders,  String? signUpProvider,  Map<String, UserStoreInfoModel> storeById,  ConsentModel? termsConsent,  ConsentModel? screenshotConsent,  ConsentModel? usageDataConsent,  List<String> analyticsInstanceIds, @JsonKey(includeFromJson: false, includeToJson: false)  bool isDeleted)?  $default,) {final _that = this;
switch (_that) {
case _UserModel() when $default != null:
return $default(_that.id,_that.email,_that.name,_that.nickname,_that.authProviders,_that.signUpProvider,_that.storeById,_that.termsConsent,_that.screenshotConsent,_that.usageDataConsent,_that.analyticsInstanceIds,_that.isDeleted);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserModel extends UserModel {
  const _UserModel({@JsonKey(includeToJson: false) required this.id, required this.email, required this.name, this.nickname,  List<String> authProviders = const [], this.signUpProvider,  Map<String, UserStoreInfoModel> storeById = const {}, this.termsConsent, this.screenshotConsent, this.usageDataConsent,  List<String> analyticsInstanceIds = const [], @JsonKey(includeFromJson: false, includeToJson: false) this.isDeleted = false}): _authProviders = authProviders,_storeById = storeById,_analyticsInstanceIds = analyticsInstanceIds,super._();
  factory _UserModel.fromJson(Map<String, dynamic> json) => _$UserModelFromJson(json);

@override@JsonKey(includeToJson: false) final  String id;
@override final  String email;
@override final  String name;
@override final  String? nickname;
 final  List<String> _authProviders;
@override@JsonKey() List<String> get authProviders {
  if (_authProviders is EqualUnmodifiableListView) return _authProviders;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_authProviders);
}

/// 가입할 때 쓴 제공자 ID. 계정을 만들 때만 저장한다. [authProviders]는 로그인할 때마다
/// 바뀌어 나중에는 알아낼 수 없다
@override final  String? signUpProvider;
 final  Map<String, UserStoreInfoModel> _storeById;
@override@JsonKey() Map<String, UserStoreInfoModel> get storeById {
  if (_storeById is EqualUnmodifiableMapView) return _storeById;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_storeById);
}

@override final  ConsentModel? termsConsent;
@override final  ConsentModel? screenshotConsent;
@override final  ConsentModel? usageDataConsent;
 final  List<String> _analyticsInstanceIds;
@override@JsonKey() List<String> get analyticsInstanceIds {
  if (_analyticsInstanceIds is EqualUnmodifiableListView) return _analyticsInstanceIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_analyticsInstanceIds);
}

/// 문서의 `deletedAt`에서 정해지므로 JSON으로 읽고 쓰지 않는다 ([UserModel.deleted])
@override@JsonKey(includeFromJson: false, includeToJson: false) final  bool isDeleted;

/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserModelCopyWith<_UserModel> get copyWith => __$UserModelCopyWithImpl<_UserModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserModel&&(identical(other.id, id) || other.id == id)&&(identical(other.email, email) || other.email == email)&&(identical(other.name, name) || other.name == name)&&(identical(other.nickname, nickname) || other.nickname == nickname)&&const DeepCollectionEquality().equals(other.authProviders, _authProviders)&&(identical(other.signUpProvider, signUpProvider) || other.signUpProvider == signUpProvider)&&const DeepCollectionEquality().equals(other.storeById, _storeById)&&(identical(other.termsConsent, termsConsent) || other.termsConsent == termsConsent)&&(identical(other.screenshotConsent, screenshotConsent) || other.screenshotConsent == screenshotConsent)&&(identical(other.usageDataConsent, usageDataConsent) || other.usageDataConsent == usageDataConsent)&&const DeepCollectionEquality().equals(other.analyticsInstanceIds, _analyticsInstanceIds)&&(identical(other.isDeleted, isDeleted) || other.isDeleted == isDeleted));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,email,name,nickname,const DeepCollectionEquality().hash(_authProviders),signUpProvider,const DeepCollectionEquality().hash(_storeById),termsConsent,screenshotConsent,usageDataConsent,const DeepCollectionEquality().hash(_analyticsInstanceIds),isDeleted);
}

@override
String toString() {
    return 'UserModel(id: $id, email: $email, name: $name, nickname: $nickname, authProviders: $authProviders, signUpProvider: $signUpProvider, storeById: $storeById, termsConsent: $termsConsent, screenshotConsent: $screenshotConsent, usageDataConsent: $usageDataConsent, analyticsInstanceIds: $analyticsInstanceIds, isDeleted: $isDeleted)';
}


}

/// @nodoc
abstract mixin class _$UserModelCopyWith<$Res> implements $UserModelCopyWith<$Res> {
  factory _$UserModelCopyWith(_UserModel value, $Res Function(_UserModel) _then) = __$UserModelCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(includeToJson: false) String id, String email, String name, String? nickname, List<String> authProviders, String? signUpProvider, Map<String, UserStoreInfoModel> storeById, ConsentModel? termsConsent, ConsentModel? screenshotConsent, ConsentModel? usageDataConsent, List<String> analyticsInstanceIds,@JsonKey(includeFromJson: false, includeToJson: false) bool isDeleted
});


@override $ConsentModelCopyWith<$Res>? get termsConsent;@override $ConsentModelCopyWith<$Res>? get screenshotConsent;@override $ConsentModelCopyWith<$Res>? get usageDataConsent;

}
/// @nodoc
class __$UserModelCopyWithImpl<$Res>
    implements _$UserModelCopyWith<$Res> {
  __$UserModelCopyWithImpl(this._self, this._then);

  final _UserModel _self;
  final $Res Function(_UserModel) _then;

/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? email = null,Object? name = null,Object? nickname = freezed,Object? authProviders = null,Object? signUpProvider = freezed,Object? storeById = null,Object? termsConsent = freezed,Object? screenshotConsent = freezed,Object? usageDataConsent = freezed,Object? analyticsInstanceIds = null,Object? isDeleted = null,}) {
  return _then(_UserModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,nickname: freezed == nickname ? _self.nickname : nickname // ignore: cast_nullable_to_non_nullable
as String?,authProviders: null == authProviders ? _self._authProviders : authProviders // ignore: cast_nullable_to_non_nullable
as List<String>,signUpProvider: freezed == signUpProvider ? _self.signUpProvider : signUpProvider // ignore: cast_nullable_to_non_nullable
as String?,storeById: null == storeById ? _self._storeById : storeById // ignore: cast_nullable_to_non_nullable
as Map<String, UserStoreInfoModel>,termsConsent: freezed == termsConsent ? _self.termsConsent : termsConsent // ignore: cast_nullable_to_non_nullable
as ConsentModel?,screenshotConsent: freezed == screenshotConsent ? _self.screenshotConsent : screenshotConsent // ignore: cast_nullable_to_non_nullable
as ConsentModel?,usageDataConsent: freezed == usageDataConsent ? _self.usageDataConsent : usageDataConsent // ignore: cast_nullable_to_non_nullable
as ConsentModel?,analyticsInstanceIds: null == analyticsInstanceIds ? _self._analyticsInstanceIds : analyticsInstanceIds // ignore: cast_nullable_to_non_nullable
as List<String>,isDeleted: null == isDeleted ? _self.isDeleted : isDeleted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentModelCopyWith<$Res>? get termsConsent {
    if (_self.termsConsent == null) {
    return null;
  }

  return $ConsentModelCopyWith<$Res>(_self.termsConsent!, (value) {
    return _then(_self.copyWith(termsConsent: value));
  });
}/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentModelCopyWith<$Res>? get screenshotConsent {
    if (_self.screenshotConsent == null) {
    return null;
  }

  return $ConsentModelCopyWith<$Res>(_self.screenshotConsent!, (value) {
    return _then(_self.copyWith(screenshotConsent: value));
  });
}/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentModelCopyWith<$Res>? get usageDataConsent {
    if (_self.usageDataConsent == null) {
    return null;
  }

  return $ConsentModelCopyWith<$Res>(_self.usageDataConsent!, (value) {
    return _then(_self.copyWith(usageDataConsent: value));
  });
}
}

// dart format on
