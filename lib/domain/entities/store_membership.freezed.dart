// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'store_membership.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$StoreMembership {

 Map<String, UserRole> get roleByUid; Set<String> get applicantUids;
/// Create a copy of StoreMembership
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoreMembershipCopyWith<StoreMembership> get copyWith => _$StoreMembershipCopyWithImpl<StoreMembership>(this as StoreMembership, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as StoreMembership;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoreMembership&&const DeepCollectionEquality().equals(other.roleByUid, _this.roleByUid)&&const DeepCollectionEquality().equals(other.applicantUids, _this.applicantUids));
}


@override
int get hashCode {
  final _this = this as StoreMembership;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.roleByUid),const DeepCollectionEquality().hash(_this.applicantUids));
}

@override
String toString() {
  final _this = this as StoreMembership;
  return 'StoreMembership(roleByUid: ${_this.roleByUid}, applicantUids: ${_this.applicantUids})';
}


}

/// @nodoc
abstract mixin class $StoreMembershipCopyWith<$Res>  {
  factory $StoreMembershipCopyWith(StoreMembership value, $Res Function(StoreMembership) _then) = _$StoreMembershipCopyWithImpl;
@useResult
$Res call({
 Map<String, UserRole> roleByUid, Set<String> applicantUids
});




}
/// @nodoc
class _$StoreMembershipCopyWithImpl<$Res>
    implements $StoreMembershipCopyWith<$Res> {
  _$StoreMembershipCopyWithImpl(this._self, this._then);

  final StoreMembership _self;
  final $Res Function(StoreMembership) _then;

/// Create a copy of StoreMembership
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? roleByUid = null,Object? applicantUids = null,}) {
  return _then(StoreMembership(
roleByUid: null == roleByUid ? _self.roleByUid : roleByUid // ignore: cast_nullable_to_non_nullable
as Map<String, UserRole>,applicantUids: null == applicantUids ? _self.applicantUids : applicantUids // ignore: cast_nullable_to_non_nullable
as Set<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [StoreMembership].
extension StoreMembershipPatterns on StoreMembership {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StoreMembership value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StoreMembership() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StoreMembership value)  $default,){
final _that = this;
switch (_that) {
case _StoreMembership():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StoreMembership value)?  $default,){
final _that = this;
switch (_that) {
case _StoreMembership() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Map<String, UserRole> roleByUid,  Set<String> applicantUids)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StoreMembership() when $default != null:
return $default(_that.roleByUid,_that.applicantUids);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Map<String, UserRole> roleByUid,  Set<String> applicantUids)  $default,) {final _that = this;
switch (_that) {
case _StoreMembership():
return $default(_that.roleByUid,_that.applicantUids);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Map<String, UserRole> roleByUid,  Set<String> applicantUids)?  $default,) {final _that = this;
switch (_that) {
case _StoreMembership() when $default != null:
return $default(_that.roleByUid,_that.applicantUids);case _:
  return null;

}
}

}

/// @nodoc


class _StoreMembership extends StoreMembership {
  const _StoreMembership({required  Map<String, UserRole> roleByUid,  Set<String> applicantUids = const <String>{}}): _roleByUid = roleByUid,_applicantUids = applicantUids,super._();
  

 final  Map<String, UserRole> _roleByUid;
@override Map<String, UserRole> get roleByUid {
  if (_roleByUid is EqualUnmodifiableMapView) return _roleByUid;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_roleByUid);
}

 final  Set<String> _applicantUids;
@override@JsonKey() Set<String> get applicantUids {
  if (_applicantUids is EqualUnmodifiableSetView) return _applicantUids;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_applicantUids);
}


/// Create a copy of StoreMembership
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StoreMembershipCopyWith<_StoreMembership> get copyWith => __$StoreMembershipCopyWithImpl<_StoreMembership>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StoreMembership&&const DeepCollectionEquality().equals(other.roleByUid, _roleByUid)&&const DeepCollectionEquality().equals(other.applicantUids, _applicantUids));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_roleByUid),const DeepCollectionEquality().hash(_applicantUids));
}

@override
String toString() {
    return 'StoreMembership(roleByUid: $roleByUid, applicantUids: $applicantUids)';
}


}

/// @nodoc
abstract mixin class _$StoreMembershipCopyWith<$Res> implements $StoreMembershipCopyWith<$Res> {
  factory _$StoreMembershipCopyWith(_StoreMembership value, $Res Function(_StoreMembership) _then) = __$StoreMembershipCopyWithImpl;
@override @useResult
$Res call({
 Map<String, UserRole> roleByUid, Set<String> applicantUids
});




}
/// @nodoc
class __$StoreMembershipCopyWithImpl<$Res>
    implements _$StoreMembershipCopyWith<$Res> {
  __$StoreMembershipCopyWithImpl(this._self, this._then);

  final _StoreMembership _self;
  final $Res Function(_StoreMembership) _then;

/// Create a copy of StoreMembership
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? roleByUid = null,Object? applicantUids = null,}) {
  return _then(_StoreMembership(
roleByUid: null == roleByUid ? _self._roleByUid : roleByUid // ignore: cast_nullable_to_non_nullable
as Map<String, UserRole>,applicantUids: null == applicantUids ? _self._applicantUids : applicantUids // ignore: cast_nullable_to_non_nullable
as Set<String>,
  ));
}


}

// dart format on
