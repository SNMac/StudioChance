// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'account_consent.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AccountConsent {

/// `User.agreedNoticeVersions`와 같다
 Map<ConsentType, int> get agreedNoticeVersions;/// 사용 데이터를 모으는 기기들의 앱 설치 ID. 동의를 철회하면 비워진다
 List<String> get analyticsInstanceIds;
/// Create a copy of AccountConsent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountConsentCopyWith<AccountConsent> get copyWith => _$AccountConsentCopyWithImpl<AccountConsent>(this as AccountConsent, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AccountConsent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountConsent&&const DeepCollectionEquality().equals(other.agreedNoticeVersions, _this.agreedNoticeVersions)&&const DeepCollectionEquality().equals(other.analyticsInstanceIds, _this.analyticsInstanceIds));
}


@override
int get hashCode {
  final _this = this as AccountConsent;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.agreedNoticeVersions),const DeepCollectionEquality().hash(_this.analyticsInstanceIds));
}

@override
String toString() {
  final _this = this as AccountConsent;
  return 'AccountConsent(agreedNoticeVersions: ${_this.agreedNoticeVersions}, analyticsInstanceIds: ${_this.analyticsInstanceIds})';
}


}

/// @nodoc
abstract mixin class $AccountConsentCopyWith<$Res>  {
  factory $AccountConsentCopyWith(AccountConsent value, $Res Function(AccountConsent) _then) = _$AccountConsentCopyWithImpl;
@useResult
$Res call({
 Map<ConsentType, int> agreedNoticeVersions, List<String> analyticsInstanceIds
});




}
/// @nodoc
class _$AccountConsentCopyWithImpl<$Res>
    implements $AccountConsentCopyWith<$Res> {
  _$AccountConsentCopyWithImpl(this._self, this._then);

  final AccountConsent _self;
  final $Res Function(AccountConsent) _then;

/// Create a copy of AccountConsent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? agreedNoticeVersions = null,Object? analyticsInstanceIds = null,}) {
  return _then(AccountConsent(
agreedNoticeVersions: null == agreedNoticeVersions ? _self.agreedNoticeVersions : agreedNoticeVersions // ignore: cast_nullable_to_non_nullable
as Map<ConsentType, int>,analyticsInstanceIds: null == analyticsInstanceIds ? _self.analyticsInstanceIds : analyticsInstanceIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [AccountConsent].
extension AccountConsentPatterns on AccountConsent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AccountConsent value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AccountConsent() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AccountConsent value)  $default,){
final _that = this;
switch (_that) {
case _AccountConsent():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AccountConsent value)?  $default,){
final _that = this;
switch (_that) {
case _AccountConsent() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Map<ConsentType, int> agreedNoticeVersions,  List<String> analyticsInstanceIds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AccountConsent() when $default != null:
return $default(_that.agreedNoticeVersions,_that.analyticsInstanceIds);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Map<ConsentType, int> agreedNoticeVersions,  List<String> analyticsInstanceIds)  $default,) {final _that = this;
switch (_that) {
case _AccountConsent():
return $default(_that.agreedNoticeVersions,_that.analyticsInstanceIds);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Map<ConsentType, int> agreedNoticeVersions,  List<String> analyticsInstanceIds)?  $default,) {final _that = this;
switch (_that) {
case _AccountConsent() when $default != null:
return $default(_that.agreedNoticeVersions,_that.analyticsInstanceIds);case _:
  return null;

}
}

}

/// @nodoc


class _AccountConsent extends AccountConsent {
  const _AccountConsent({ Map<ConsentType, int> agreedNoticeVersions = const {},  List<String> analyticsInstanceIds = const []}): _agreedNoticeVersions = agreedNoticeVersions,_analyticsInstanceIds = analyticsInstanceIds,super._();
  

/// `User.agreedNoticeVersions`와 같다
 final  Map<ConsentType, int> _agreedNoticeVersions;
/// `User.agreedNoticeVersions`와 같다
@override@JsonKey() Map<ConsentType, int> get agreedNoticeVersions {
  if (_agreedNoticeVersions is EqualUnmodifiableMapView) return _agreedNoticeVersions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_agreedNoticeVersions);
}

/// 사용 데이터를 모으는 기기들의 앱 설치 ID. 동의를 철회하면 비워진다
 final  List<String> _analyticsInstanceIds;
/// 사용 데이터를 모으는 기기들의 앱 설치 ID. 동의를 철회하면 비워진다
@override@JsonKey() List<String> get analyticsInstanceIds {
  if (_analyticsInstanceIds is EqualUnmodifiableListView) return _analyticsInstanceIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_analyticsInstanceIds);
}


/// Create a copy of AccountConsent
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountConsentCopyWith<_AccountConsent> get copyWith => __$AccountConsentCopyWithImpl<_AccountConsent>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountConsent&&const DeepCollectionEquality().equals(other.agreedNoticeVersions, _agreedNoticeVersions)&&const DeepCollectionEquality().equals(other.analyticsInstanceIds, _analyticsInstanceIds));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_agreedNoticeVersions),const DeepCollectionEquality().hash(_analyticsInstanceIds));
}

@override
String toString() {
    return 'AccountConsent(agreedNoticeVersions: $agreedNoticeVersions, analyticsInstanceIds: $analyticsInstanceIds)';
}


}

/// @nodoc
abstract mixin class _$AccountConsentCopyWith<$Res> implements $AccountConsentCopyWith<$Res> {
  factory _$AccountConsentCopyWith(_AccountConsent value, $Res Function(_AccountConsent) _then) = __$AccountConsentCopyWithImpl;
@override @useResult
$Res call({
 Map<ConsentType, int> agreedNoticeVersions, List<String> analyticsInstanceIds
});




}
/// @nodoc
class __$AccountConsentCopyWithImpl<$Res>
    implements _$AccountConsentCopyWith<$Res> {
  __$AccountConsentCopyWithImpl(this._self, this._then);

  final _AccountConsent _self;
  final $Res Function(_AccountConsent) _then;

/// Create a copy of AccountConsent
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? agreedNoticeVersions = null,Object? analyticsInstanceIds = null,}) {
  return _then(_AccountConsent(
agreedNoticeVersions: null == agreedNoticeVersions ? _self._agreedNoticeVersions : agreedNoticeVersions // ignore: cast_nullable_to_non_nullable
as Map<ConsentType, int>,analyticsInstanceIds: null == analyticsInstanceIds ? _self._analyticsInstanceIds : analyticsInstanceIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
