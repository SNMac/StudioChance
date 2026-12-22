// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'stats_reservation.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$StatsReservation {

 String get storeId; ReservationStatus get status; String get customerName; String get customerPhone; int get headCount; DateTime get startTime; ReservationPlatform get platform; int get totalPrice;
/// Create a copy of StatsReservation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StatsReservationCopyWith<StatsReservation> get copyWith => _$StatsReservationCopyWithImpl<StatsReservation>(this as StatsReservation, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as StatsReservation;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StatsReservation&&(identical(other.storeId, _this.storeId) || other.storeId == _this.storeId)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.customerName, _this.customerName) || other.customerName == _this.customerName)&&(identical(other.customerPhone, _this.customerPhone) || other.customerPhone == _this.customerPhone)&&(identical(other.headCount, _this.headCount) || other.headCount == _this.headCount)&&(identical(other.startTime, _this.startTime) || other.startTime == _this.startTime)&&(identical(other.platform, _this.platform) || other.platform == _this.platform)&&(identical(other.totalPrice, _this.totalPrice) || other.totalPrice == _this.totalPrice));
}


@override
int get hashCode {
  final _this = this as StatsReservation;
  return Object.hash(runtimeType,_this.storeId,_this.status,_this.customerName,_this.customerPhone,_this.headCount,_this.startTime,_this.platform,_this.totalPrice);
}

@override
String toString() {
  final _this = this as StatsReservation;
  return 'StatsReservation(storeId: ${_this.storeId}, status: ${_this.status}, customerName: ${_this.customerName}, customerPhone: ${_this.customerPhone}, headCount: ${_this.headCount}, startTime: ${_this.startTime}, platform: ${_this.platform}, totalPrice: ${_this.totalPrice})';
}


}

/// @nodoc
abstract mixin class $StatsReservationCopyWith<$Res>  {
  factory $StatsReservationCopyWith(StatsReservation value, $Res Function(StatsReservation) _then) = _$StatsReservationCopyWithImpl;
@useResult
$Res call({
 String storeId, ReservationStatus status, String customerName, String customerPhone, int headCount, DateTime startTime, ReservationPlatform platform, int totalPrice
});




}
/// @nodoc
class _$StatsReservationCopyWithImpl<$Res>
    implements $StatsReservationCopyWith<$Res> {
  _$StatsReservationCopyWithImpl(this._self, this._then);

  final StatsReservation _self;
  final $Res Function(StatsReservation) _then;

/// Create a copy of StatsReservation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? storeId = null,Object? status = null,Object? customerName = null,Object? customerPhone = null,Object? headCount = null,Object? startTime = null,Object? platform = null,Object? totalPrice = null,}) {
  return _then(StatsReservation(
storeId: null == storeId ? _self.storeId : storeId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ReservationStatus,customerName: null == customerName ? _self.customerName : customerName // ignore: cast_nullable_to_non_nullable
as String,customerPhone: null == customerPhone ? _self.customerPhone : customerPhone // ignore: cast_nullable_to_non_nullable
as String,headCount: null == headCount ? _self.headCount : headCount // ignore: cast_nullable_to_non_nullable
as int,startTime: null == startTime ? _self.startTime : startTime // ignore: cast_nullable_to_non_nullable
as DateTime,platform: null == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as ReservationPlatform,totalPrice: null == totalPrice ? _self.totalPrice : totalPrice // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [StatsReservation].
extension StatsReservationPatterns on StatsReservation {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StatsReservation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StatsReservation() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StatsReservation value)  $default,){
final _that = this;
switch (_that) {
case _StatsReservation():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StatsReservation value)?  $default,){
final _that = this;
switch (_that) {
case _StatsReservation() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String storeId,  ReservationStatus status,  String customerName,  String customerPhone,  int headCount,  DateTime startTime,  ReservationPlatform platform,  int totalPrice)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StatsReservation() when $default != null:
return $default(_that.storeId,_that.status,_that.customerName,_that.customerPhone,_that.headCount,_that.startTime,_that.platform,_that.totalPrice);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String storeId,  ReservationStatus status,  String customerName,  String customerPhone,  int headCount,  DateTime startTime,  ReservationPlatform platform,  int totalPrice)  $default,) {final _that = this;
switch (_that) {
case _StatsReservation():
return $default(_that.storeId,_that.status,_that.customerName,_that.customerPhone,_that.headCount,_that.startTime,_that.platform,_that.totalPrice);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String storeId,  ReservationStatus status,  String customerName,  String customerPhone,  int headCount,  DateTime startTime,  ReservationPlatform platform,  int totalPrice)?  $default,) {final _that = this;
switch (_that) {
case _StatsReservation() when $default != null:
return $default(_that.storeId,_that.status,_that.customerName,_that.customerPhone,_that.headCount,_that.startTime,_that.platform,_that.totalPrice);case _:
  return null;

}
}

}

/// @nodoc


class _StatsReservation implements StatsReservation {
  const _StatsReservation({required this.storeId, required this.status, required this.customerName, required this.customerPhone, required this.headCount, required this.startTime, required this.platform, required this.totalPrice});
  

@override final  String storeId;
@override final  ReservationStatus status;
@override final  String customerName;
@override final  String customerPhone;
@override final  int headCount;
@override final  DateTime startTime;
@override final  ReservationPlatform platform;
@override final  int totalPrice;

/// Create a copy of StatsReservation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StatsReservationCopyWith<_StatsReservation> get copyWith => __$StatsReservationCopyWithImpl<_StatsReservation>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StatsReservation&&(identical(other.storeId, storeId) || other.storeId == storeId)&&(identical(other.status, status) || other.status == status)&&(identical(other.customerName, customerName) || other.customerName == customerName)&&(identical(other.customerPhone, customerPhone) || other.customerPhone == customerPhone)&&(identical(other.headCount, headCount) || other.headCount == headCount)&&(identical(other.startTime, startTime) || other.startTime == startTime)&&(identical(other.platform, platform) || other.platform == platform)&&(identical(other.totalPrice, totalPrice) || other.totalPrice == totalPrice));
}


@override
int get hashCode {
    return Object.hash(runtimeType,storeId,status,customerName,customerPhone,headCount,startTime,platform,totalPrice);
}

@override
String toString() {
    return 'StatsReservation(storeId: $storeId, status: $status, customerName: $customerName, customerPhone: $customerPhone, headCount: $headCount, startTime: $startTime, platform: $platform, totalPrice: $totalPrice)';
}


}

/// @nodoc
abstract mixin class _$StatsReservationCopyWith<$Res> implements $StatsReservationCopyWith<$Res> {
  factory _$StatsReservationCopyWith(_StatsReservation value, $Res Function(_StatsReservation) _then) = __$StatsReservationCopyWithImpl;
@override @useResult
$Res call({
 String storeId, ReservationStatus status, String customerName, String customerPhone, int headCount, DateTime startTime, ReservationPlatform platform, int totalPrice
});




}
/// @nodoc
class __$StatsReservationCopyWithImpl<$Res>
    implements _$StatsReservationCopyWith<$Res> {
  __$StatsReservationCopyWithImpl(this._self, this._then);

  final _StatsReservation _self;
  final $Res Function(_StatsReservation) _then;

/// Create a copy of StatsReservation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? storeId = null,Object? status = null,Object? customerName = null,Object? customerPhone = null,Object? headCount = null,Object? startTime = null,Object? platform = null,Object? totalPrice = null,}) {
  return _then(_StatsReservation(
storeId: null == storeId ? _self.storeId : storeId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ReservationStatus,customerName: null == customerName ? _self.customerName : customerName // ignore: cast_nullable_to_non_nullable
as String,customerPhone: null == customerPhone ? _self.customerPhone : customerPhone // ignore: cast_nullable_to_non_nullable
as String,headCount: null == headCount ? _self.headCount : headCount // ignore: cast_nullable_to_non_nullable
as int,startTime: null == startTime ? _self.startTime : startTime // ignore: cast_nullable_to_non_nullable
as DateTime,platform: null == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as ReservationPlatform,totalPrice: null == totalPrice ? _self.totalPrice : totalPrice // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
