// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'reservation_stats.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ReservationTally {

 int get count; int? get amount;
/// Create a copy of ReservationTally
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<ReservationTally> get copyWith => _$ReservationTallyCopyWithImpl<ReservationTally>(this as ReservationTally, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReservationTally;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReservationTally&&(identical(other.count, _this.count) || other.count == _this.count)&&(identical(other.amount, _this.amount) || other.amount == _this.amount));
}


@override
int get hashCode {
  final _this = this as ReservationTally;
  return Object.hash(runtimeType,_this.count,_this.amount);
}

@override
String toString() {
  final _this = this as ReservationTally;
  return 'ReservationTally(count: ${_this.count}, amount: ${_this.amount})';
}


}

/// @nodoc
abstract mixin class $ReservationTallyCopyWith<$Res>  {
  factory $ReservationTallyCopyWith(ReservationTally value, $Res Function(ReservationTally) _then) = _$ReservationTallyCopyWithImpl;
@useResult
$Res call({
 int count, int? amount
});




}
/// @nodoc
class _$ReservationTallyCopyWithImpl<$Res>
    implements $ReservationTallyCopyWith<$Res> {
  _$ReservationTallyCopyWithImpl(this._self, this._then);

  final ReservationTally _self;
  final $Res Function(ReservationTally) _then;

/// Create a copy of ReservationTally
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? count = null,Object? amount = freezed,}) {
  return _then(ReservationTally(
count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [ReservationTally].
extension ReservationTallyPatterns on ReservationTally {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReservationTally value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReservationTally() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReservationTally value)  $default,){
final _that = this;
switch (_that) {
case _ReservationTally():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReservationTally value)?  $default,){
final _that = this;
switch (_that) {
case _ReservationTally() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int count,  int? amount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReservationTally() when $default != null:
return $default(_that.count,_that.amount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int count,  int? amount)  $default,) {final _that = this;
switch (_that) {
case _ReservationTally():
return $default(_that.count,_that.amount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int count,  int? amount)?  $default,) {final _that = this;
switch (_that) {
case _ReservationTally() when $default != null:
return $default(_that.count,_that.amount);case _:
  return null;

}
}

}

/// @nodoc


class _ReservationTally implements ReservationTally {
  const _ReservationTally({required this.count, required this.amount});
  

@override final  int count;
@override final  int? amount;

/// Create a copy of ReservationTally
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReservationTallyCopyWith<_ReservationTally> get copyWith => __$ReservationTallyCopyWithImpl<_ReservationTally>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReservationTally&&(identical(other.count, count) || other.count == count)&&(identical(other.amount, amount) || other.amount == amount));
}


@override
int get hashCode {
    return Object.hash(runtimeType,count,amount);
}

@override
String toString() {
    return 'ReservationTally(count: $count, amount: $amount)';
}


}

/// @nodoc
abstract mixin class _$ReservationTallyCopyWith<$Res> implements $ReservationTallyCopyWith<$Res> {
  factory _$ReservationTallyCopyWith(_ReservationTally value, $Res Function(_ReservationTally) _then) = __$ReservationTallyCopyWithImpl;
@override @useResult
$Res call({
 int count, int? amount
});




}
/// @nodoc
class __$ReservationTallyCopyWithImpl<$Res>
    implements _$ReservationTallyCopyWith<$Res> {
  __$ReservationTallyCopyWithImpl(this._self, this._then);

  final _ReservationTally _self;
  final $Res Function(_ReservationTally) _then;

/// Create a copy of ReservationTally
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? count = null,Object? amount = freezed,}) {
  return _then(_ReservationTally(
count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc
mixin _$StatsBar {

 DateTime get start; ReservationTally get confirmed;
/// Create a copy of StatsBar
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StatsBarCopyWith<StatsBar> get copyWith => _$StatsBarCopyWithImpl<StatsBar>(this as StatsBar, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as StatsBar;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StatsBar&&(identical(other.start, _this.start) || other.start == _this.start)&&(identical(other.confirmed, _this.confirmed) || other.confirmed == _this.confirmed));
}


@override
int get hashCode {
  final _this = this as StatsBar;
  return Object.hash(runtimeType,_this.start,_this.confirmed);
}

@override
String toString() {
  final _this = this as StatsBar;
  return 'StatsBar(start: ${_this.start}, confirmed: ${_this.confirmed})';
}


}

/// @nodoc
abstract mixin class $StatsBarCopyWith<$Res>  {
  factory $StatsBarCopyWith(StatsBar value, $Res Function(StatsBar) _then) = _$StatsBarCopyWithImpl;
@useResult
$Res call({
 DateTime start, ReservationTally confirmed
});


$ReservationTallyCopyWith<$Res> get confirmed;

}
/// @nodoc
class _$StatsBarCopyWithImpl<$Res>
    implements $StatsBarCopyWith<$Res> {
  _$StatsBarCopyWithImpl(this._self, this._then);

  final StatsBar _self;
  final $Res Function(StatsBar) _then;

/// Create a copy of StatsBar
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? start = null,Object? confirmed = null,}) {
  return _then(StatsBar(
start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,confirmed: null == confirmed ? _self.confirmed : confirmed // ignore: cast_nullable_to_non_nullable
as ReservationTally,
  ));
}
/// Create a copy of StatsBar
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res> get confirmed {
  
  return $ReservationTallyCopyWith<$Res>(_self.confirmed, (value) {
    return _then(_self.copyWith(confirmed: value));
  });
}
}


/// Adds pattern-matching-related methods to [StatsBar].
extension StatsBarPatterns on StatsBar {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StatsBar value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StatsBar() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StatsBar value)  $default,){
final _that = this;
switch (_that) {
case _StatsBar():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StatsBar value)?  $default,){
final _that = this;
switch (_that) {
case _StatsBar() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime start,  ReservationTally confirmed)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StatsBar() when $default != null:
return $default(_that.start,_that.confirmed);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime start,  ReservationTally confirmed)  $default,) {final _that = this;
switch (_that) {
case _StatsBar():
return $default(_that.start,_that.confirmed);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime start,  ReservationTally confirmed)?  $default,) {final _that = this;
switch (_that) {
case _StatsBar() when $default != null:
return $default(_that.start,_that.confirmed);case _:
  return null;

}
}

}

/// @nodoc


class _StatsBar implements StatsBar {
  const _StatsBar({required this.start, required this.confirmed});
  

@override final  DateTime start;
@override final  ReservationTally confirmed;

/// Create a copy of StatsBar
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StatsBarCopyWith<_StatsBar> get copyWith => __$StatsBarCopyWithImpl<_StatsBar>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StatsBar&&(identical(other.start, start) || other.start == start)&&(identical(other.confirmed, confirmed) || other.confirmed == confirmed));
}


@override
int get hashCode {
    return Object.hash(runtimeType,start,confirmed);
}

@override
String toString() {
    return 'StatsBar(start: $start, confirmed: $confirmed)';
}


}

/// @nodoc
abstract mixin class _$StatsBarCopyWith<$Res> implements $StatsBarCopyWith<$Res> {
  factory _$StatsBarCopyWith(_StatsBar value, $Res Function(_StatsBar) _then) = __$StatsBarCopyWithImpl;
@override @useResult
$Res call({
 DateTime start, ReservationTally confirmed
});


@override $ReservationTallyCopyWith<$Res> get confirmed;

}
/// @nodoc
class __$StatsBarCopyWithImpl<$Res>
    implements _$StatsBarCopyWith<$Res> {
  __$StatsBarCopyWithImpl(this._self, this._then);

  final _StatsBar _self;
  final $Res Function(_StatsBar) _then;

/// Create a copy of StatsBar
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? start = null,Object? confirmed = null,}) {
  return _then(_StatsBar(
start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,confirmed: null == confirmed ? _self.confirmed : confirmed // ignore: cast_nullable_to_non_nullable
as ReservationTally,
  ));
}

/// Create a copy of StatsBar
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res> get confirmed {
  
  return $ReservationTallyCopyWith<$Res>(_self.confirmed, (value) {
    return _then(_self.copyWith(confirmed: value));
  });
}
}

/// @nodoc
mixin _$CustomerVisits {

 String get name; String get phone; int get count;
/// Create a copy of CustomerVisits
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CustomerVisitsCopyWith<CustomerVisits> get copyWith => _$CustomerVisitsCopyWithImpl<CustomerVisits>(this as CustomerVisits, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CustomerVisits;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CustomerVisits&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.count, _this.count) || other.count == _this.count));
}


@override
int get hashCode {
  final _this = this as CustomerVisits;
  return Object.hash(runtimeType,_this.name,_this.phone,_this.count);
}

@override
String toString() {
  final _this = this as CustomerVisits;
  return 'CustomerVisits(name: ${_this.name}, phone: ${_this.phone}, count: ${_this.count})';
}


}

/// @nodoc
abstract mixin class $CustomerVisitsCopyWith<$Res>  {
  factory $CustomerVisitsCopyWith(CustomerVisits value, $Res Function(CustomerVisits) _then) = _$CustomerVisitsCopyWithImpl;
@useResult
$Res call({
 String name, String phone, int count
});




}
/// @nodoc
class _$CustomerVisitsCopyWithImpl<$Res>
    implements $CustomerVisitsCopyWith<$Res> {
  _$CustomerVisitsCopyWithImpl(this._self, this._then);

  final CustomerVisits _self;
  final $Res Function(CustomerVisits) _then;

/// Create a copy of CustomerVisits
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? phone = null,Object? count = null,}) {
  return _then(CustomerVisits(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [CustomerVisits].
extension CustomerVisitsPatterns on CustomerVisits {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CustomerVisits value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CustomerVisits() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CustomerVisits value)  $default,){
final _that = this;
switch (_that) {
case _CustomerVisits():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CustomerVisits value)?  $default,){
final _that = this;
switch (_that) {
case _CustomerVisits() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String phone,  int count)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CustomerVisits() when $default != null:
return $default(_that.name,_that.phone,_that.count);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String phone,  int count)  $default,) {final _that = this;
switch (_that) {
case _CustomerVisits():
return $default(_that.name,_that.phone,_that.count);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String phone,  int count)?  $default,) {final _that = this;
switch (_that) {
case _CustomerVisits() when $default != null:
return $default(_that.name,_that.phone,_that.count);case _:
  return null;

}
}

}

/// @nodoc


class _CustomerVisits implements CustomerVisits {
  const _CustomerVisits({required this.name, required this.phone, required this.count});
  

@override final  String name;
@override final  String phone;
@override final  int count;

/// Create a copy of CustomerVisits
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CustomerVisitsCopyWith<_CustomerVisits> get copyWith => __$CustomerVisitsCopyWithImpl<_CustomerVisits>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CustomerVisits&&(identical(other.name, name) || other.name == name)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.count, count) || other.count == count));
}


@override
int get hashCode {
    return Object.hash(runtimeType,name,phone,count);
}

@override
String toString() {
    return 'CustomerVisits(name: $name, phone: $phone, count: $count)';
}


}

/// @nodoc
abstract mixin class _$CustomerVisitsCopyWith<$Res> implements $CustomerVisitsCopyWith<$Res> {
  factory _$CustomerVisitsCopyWith(_CustomerVisits value, $Res Function(_CustomerVisits) _then) = __$CustomerVisitsCopyWithImpl;
@override @useResult
$Res call({
 String name, String phone, int count
});




}
/// @nodoc
class __$CustomerVisitsCopyWithImpl<$Res>
    implements _$CustomerVisitsCopyWith<$Res> {
  __$CustomerVisitsCopyWithImpl(this._self, this._then);

  final _CustomerVisits _self;
  final $Res Function(_CustomerVisits) _then;

/// Create a copy of CustomerVisits
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? phone = null,Object? count = null,}) {
  return _then(_CustomerVisits(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$StoreStats {

 UserStoreInfo get store; int? get revenue; int get visitors;
/// Create a copy of StoreStats
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoreStatsCopyWith<StoreStats> get copyWith => _$StoreStatsCopyWithImpl<StoreStats>(this as StoreStats, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as StoreStats;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoreStats&&(identical(other.store, _this.store) || other.store == _this.store)&&(identical(other.revenue, _this.revenue) || other.revenue == _this.revenue)&&(identical(other.visitors, _this.visitors) || other.visitors == _this.visitors));
}


@override
int get hashCode {
  final _this = this as StoreStats;
  return Object.hash(runtimeType,_this.store,_this.revenue,_this.visitors);
}

@override
String toString() {
  final _this = this as StoreStats;
  return 'StoreStats(store: ${_this.store}, revenue: ${_this.revenue}, visitors: ${_this.visitors})';
}


}

/// @nodoc
abstract mixin class $StoreStatsCopyWith<$Res>  {
  factory $StoreStatsCopyWith(StoreStats value, $Res Function(StoreStats) _then) = _$StoreStatsCopyWithImpl;
@useResult
$Res call({
 UserStoreInfo store, int? revenue, int visitors
});


$UserStoreInfoCopyWith<$Res> get store;

}
/// @nodoc
class _$StoreStatsCopyWithImpl<$Res>
    implements $StoreStatsCopyWith<$Res> {
  _$StoreStatsCopyWithImpl(this._self, this._then);

  final StoreStats _self;
  final $Res Function(StoreStats) _then;

/// Create a copy of StoreStats
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? store = null,Object? revenue = freezed,Object? visitors = null,}) {
  return _then(StoreStats(
store: null == store ? _self.store : store // ignore: cast_nullable_to_non_nullable
as UserStoreInfo,revenue: freezed == revenue ? _self.revenue : revenue // ignore: cast_nullable_to_non_nullable
as int?,visitors: null == visitors ? _self.visitors : visitors // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of StoreStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UserStoreInfoCopyWith<$Res> get store {
  
  return $UserStoreInfoCopyWith<$Res>(_self.store, (value) {
    return _then(_self.copyWith(store: value));
  });
}
}


/// Adds pattern-matching-related methods to [StoreStats].
extension StoreStatsPatterns on StoreStats {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StoreStats value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StoreStats() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StoreStats value)  $default,){
final _that = this;
switch (_that) {
case _StoreStats():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StoreStats value)?  $default,){
final _that = this;
switch (_that) {
case _StoreStats() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( UserStoreInfo store,  int? revenue,  int visitors)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StoreStats() when $default != null:
return $default(_that.store,_that.revenue,_that.visitors);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( UserStoreInfo store,  int? revenue,  int visitors)  $default,) {final _that = this;
switch (_that) {
case _StoreStats():
return $default(_that.store,_that.revenue,_that.visitors);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( UserStoreInfo store,  int? revenue,  int visitors)?  $default,) {final _that = this;
switch (_that) {
case _StoreStats() when $default != null:
return $default(_that.store,_that.revenue,_that.visitors);case _:
  return null;

}
}

}

/// @nodoc


class _StoreStats implements StoreStats {
  const _StoreStats({required this.store, required this.revenue, required this.visitors});
  

@override final  UserStoreInfo store;
@override final  int? revenue;
@override final  int visitors;

/// Create a copy of StoreStats
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StoreStatsCopyWith<_StoreStats> get copyWith => __$StoreStatsCopyWithImpl<_StoreStats>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StoreStats&&(identical(other.store, store) || other.store == store)&&(identical(other.revenue, revenue) || other.revenue == revenue)&&(identical(other.visitors, visitors) || other.visitors == visitors));
}


@override
int get hashCode {
    return Object.hash(runtimeType,store,revenue,visitors);
}

@override
String toString() {
    return 'StoreStats(store: $store, revenue: $revenue, visitors: $visitors)';
}


}

/// @nodoc
abstract mixin class _$StoreStatsCopyWith<$Res> implements $StoreStatsCopyWith<$Res> {
  factory _$StoreStatsCopyWith(_StoreStats value, $Res Function(_StoreStats) _then) = __$StoreStatsCopyWithImpl;
@override @useResult
$Res call({
 UserStoreInfo store, int? revenue, int visitors
});


@override $UserStoreInfoCopyWith<$Res> get store;

}
/// @nodoc
class __$StoreStatsCopyWithImpl<$Res>
    implements _$StoreStatsCopyWith<$Res> {
  __$StoreStatsCopyWithImpl(this._self, this._then);

  final _StoreStats _self;
  final $Res Function(_StoreStats) _then;

/// Create a copy of StoreStats
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? store = null,Object? revenue = freezed,Object? visitors = null,}) {
  return _then(_StoreStats(
store: null == store ? _self.store : store // ignore: cast_nullable_to_non_nullable
as UserStoreInfo,revenue: freezed == revenue ? _self.revenue : revenue // ignore: cast_nullable_to_non_nullable
as int?,visitors: null == visitors ? _self.visitors : visitors // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of StoreStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UserStoreInfoCopyWith<$Res> get store {
  
  return $UserStoreInfoCopyWith<$Res>(_self.store, (value) {
    return _then(_self.copyWith(store: value));
  });
}
}

/// @nodoc
mixin _$ReservationStats {

 ReservationTally get confirmed; ReservationTally get pending; ReservationTally get canceled;/// 지난 기간의 확정 예약. 전체 기간(년)은 비교할 기간이 없어, 서버에 닿지 못하면
/// 구할 수 없어 null이다
 ReservationTally? get previousConfirmed; List<StatsBar> get bars;/// 플랫폼별 확정 예약 건수. 예약이 없는 플랫폼도 0으로 담는다
 Map<ReservationPlatform, int> get platformCounts;/// 방문 횟수가 많은 순 상위 [topCustomerCount]명
 List<CustomerVisits> get topCustomers;/// 고른 점포 순서 그대로의 점포별 매출과 방문자
 List<StoreStats> get stores;/// 고른 기간과 무관하게 지금을 기준으로 한 확정 예약. 서버에 닿지 못하면 null이다
 ReservationTally? get today; ReservationTally? get thisMonth; ReservationTally? get thisYear;/// 서버에 닿지 못해 기기에 저장된 예약으로 집계한 점포가 있는지. 이 기기에서 연 적
/// 없는 기간은 저장된 예약이 없거나 일부뿐이라 실제보다 적을 수 있다
 bool get isFromCache;
/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReservationStatsCopyWith<ReservationStats> get copyWith => _$ReservationStatsCopyWithImpl<ReservationStats>(this as ReservationStats, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReservationStats;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReservationStats&&(identical(other.confirmed, _this.confirmed) || other.confirmed == _this.confirmed)&&(identical(other.pending, _this.pending) || other.pending == _this.pending)&&(identical(other.canceled, _this.canceled) || other.canceled == _this.canceled)&&(identical(other.previousConfirmed, _this.previousConfirmed) || other.previousConfirmed == _this.previousConfirmed)&&const DeepCollectionEquality().equals(other.bars, _this.bars)&&const DeepCollectionEquality().equals(other.platformCounts, _this.platformCounts)&&const DeepCollectionEquality().equals(other.topCustomers, _this.topCustomers)&&const DeepCollectionEquality().equals(other.stores, _this.stores)&&(identical(other.today, _this.today) || other.today == _this.today)&&(identical(other.thisMonth, _this.thisMonth) || other.thisMonth == _this.thisMonth)&&(identical(other.thisYear, _this.thisYear) || other.thisYear == _this.thisYear)&&(identical(other.isFromCache, _this.isFromCache) || other.isFromCache == _this.isFromCache));
}


@override
int get hashCode {
  final _this = this as ReservationStats;
  return Object.hash(runtimeType,_this.confirmed,_this.pending,_this.canceled,_this.previousConfirmed,const DeepCollectionEquality().hash(_this.bars),const DeepCollectionEquality().hash(_this.platformCounts),const DeepCollectionEquality().hash(_this.topCustomers),const DeepCollectionEquality().hash(_this.stores),_this.today,_this.thisMonth,_this.thisYear,_this.isFromCache);
}

@override
String toString() {
  final _this = this as ReservationStats;
  return 'ReservationStats(confirmed: ${_this.confirmed}, pending: ${_this.pending}, canceled: ${_this.canceled}, previousConfirmed: ${_this.previousConfirmed}, bars: ${_this.bars}, platformCounts: ${_this.platformCounts}, topCustomers: ${_this.topCustomers}, stores: ${_this.stores}, today: ${_this.today}, thisMonth: ${_this.thisMonth}, thisYear: ${_this.thisYear}, isFromCache: ${_this.isFromCache})';
}


}

/// @nodoc
abstract mixin class $ReservationStatsCopyWith<$Res>  {
  factory $ReservationStatsCopyWith(ReservationStats value, $Res Function(ReservationStats) _then) = _$ReservationStatsCopyWithImpl;
@useResult
$Res call({
 ReservationTally confirmed, ReservationTally pending, ReservationTally canceled, ReservationTally? previousConfirmed, List<StatsBar> bars, Map<ReservationPlatform, int> platformCounts, List<CustomerVisits> topCustomers, List<StoreStats> stores, ReservationTally? today, ReservationTally? thisMonth, ReservationTally? thisYear, bool isFromCache
});


$ReservationTallyCopyWith<$Res> get confirmed;$ReservationTallyCopyWith<$Res> get pending;$ReservationTallyCopyWith<$Res> get canceled;$ReservationTallyCopyWith<$Res>? get previousConfirmed;$ReservationTallyCopyWith<$Res>? get today;$ReservationTallyCopyWith<$Res>? get thisMonth;$ReservationTallyCopyWith<$Res>? get thisYear;

}
/// @nodoc
class _$ReservationStatsCopyWithImpl<$Res>
    implements $ReservationStatsCopyWith<$Res> {
  _$ReservationStatsCopyWithImpl(this._self, this._then);

  final ReservationStats _self;
  final $Res Function(ReservationStats) _then;

/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? confirmed = null,Object? pending = null,Object? canceled = null,Object? previousConfirmed = freezed,Object? bars = null,Object? platformCounts = null,Object? topCustomers = null,Object? stores = null,Object? today = freezed,Object? thisMonth = freezed,Object? thisYear = freezed,Object? isFromCache = null,}) {
  return _then(ReservationStats(
confirmed: null == confirmed ? _self.confirmed : confirmed // ignore: cast_nullable_to_non_nullable
as ReservationTally,pending: null == pending ? _self.pending : pending // ignore: cast_nullable_to_non_nullable
as ReservationTally,canceled: null == canceled ? _self.canceled : canceled // ignore: cast_nullable_to_non_nullable
as ReservationTally,previousConfirmed: freezed == previousConfirmed ? _self.previousConfirmed : previousConfirmed // ignore: cast_nullable_to_non_nullable
as ReservationTally?,bars: null == bars ? _self.bars : bars // ignore: cast_nullable_to_non_nullable
as List<StatsBar>,platformCounts: null == platformCounts ? _self.platformCounts : platformCounts // ignore: cast_nullable_to_non_nullable
as Map<ReservationPlatform, int>,topCustomers: null == topCustomers ? _self.topCustomers : topCustomers // ignore: cast_nullable_to_non_nullable
as List<CustomerVisits>,stores: null == stores ? _self.stores : stores // ignore: cast_nullable_to_non_nullable
as List<StoreStats>,today: freezed == today ? _self.today : today // ignore: cast_nullable_to_non_nullable
as ReservationTally?,thisMonth: freezed == thisMonth ? _self.thisMonth : thisMonth // ignore: cast_nullable_to_non_nullable
as ReservationTally?,thisYear: freezed == thisYear ? _self.thisYear : thisYear // ignore: cast_nullable_to_non_nullable
as ReservationTally?,isFromCache: null == isFromCache ? _self.isFromCache : isFromCache // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res> get confirmed {
  
  return $ReservationTallyCopyWith<$Res>(_self.confirmed, (value) {
    return _then(_self.copyWith(confirmed: value));
  });
}/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res> get pending {
  
  return $ReservationTallyCopyWith<$Res>(_self.pending, (value) {
    return _then(_self.copyWith(pending: value));
  });
}/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res> get canceled {
  
  return $ReservationTallyCopyWith<$Res>(_self.canceled, (value) {
    return _then(_self.copyWith(canceled: value));
  });
}/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res>? get previousConfirmed {
    if (_self.previousConfirmed == null) {
    return null;
  }

  return $ReservationTallyCopyWith<$Res>(_self.previousConfirmed!, (value) {
    return _then(_self.copyWith(previousConfirmed: value));
  });
}/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res>? get today {
    if (_self.today == null) {
    return null;
  }

  return $ReservationTallyCopyWith<$Res>(_self.today!, (value) {
    return _then(_self.copyWith(today: value));
  });
}/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res>? get thisMonth {
    if (_self.thisMonth == null) {
    return null;
  }

  return $ReservationTallyCopyWith<$Res>(_self.thisMonth!, (value) {
    return _then(_self.copyWith(thisMonth: value));
  });
}/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res>? get thisYear {
    if (_self.thisYear == null) {
    return null;
  }

  return $ReservationTallyCopyWith<$Res>(_self.thisYear!, (value) {
    return _then(_self.copyWith(thisYear: value));
  });
}
}


/// Adds pattern-matching-related methods to [ReservationStats].
extension ReservationStatsPatterns on ReservationStats {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReservationStats value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReservationStats() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReservationStats value)  $default,){
final _that = this;
switch (_that) {
case _ReservationStats():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReservationStats value)?  $default,){
final _that = this;
switch (_that) {
case _ReservationStats() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ReservationTally confirmed,  ReservationTally pending,  ReservationTally canceled,  ReservationTally? previousConfirmed,  List<StatsBar> bars,  Map<ReservationPlatform, int> platformCounts,  List<CustomerVisits> topCustomers,  List<StoreStats> stores,  ReservationTally? today,  ReservationTally? thisMonth,  ReservationTally? thisYear,  bool isFromCache)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReservationStats() when $default != null:
return $default(_that.confirmed,_that.pending,_that.canceled,_that.previousConfirmed,_that.bars,_that.platformCounts,_that.topCustomers,_that.stores,_that.today,_that.thisMonth,_that.thisYear,_that.isFromCache);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ReservationTally confirmed,  ReservationTally pending,  ReservationTally canceled,  ReservationTally? previousConfirmed,  List<StatsBar> bars,  Map<ReservationPlatform, int> platformCounts,  List<CustomerVisits> topCustomers,  List<StoreStats> stores,  ReservationTally? today,  ReservationTally? thisMonth,  ReservationTally? thisYear,  bool isFromCache)  $default,) {final _that = this;
switch (_that) {
case _ReservationStats():
return $default(_that.confirmed,_that.pending,_that.canceled,_that.previousConfirmed,_that.bars,_that.platformCounts,_that.topCustomers,_that.stores,_that.today,_that.thisMonth,_that.thisYear,_that.isFromCache);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ReservationTally confirmed,  ReservationTally pending,  ReservationTally canceled,  ReservationTally? previousConfirmed,  List<StatsBar> bars,  Map<ReservationPlatform, int> platformCounts,  List<CustomerVisits> topCustomers,  List<StoreStats> stores,  ReservationTally? today,  ReservationTally? thisMonth,  ReservationTally? thisYear,  bool isFromCache)?  $default,) {final _that = this;
switch (_that) {
case _ReservationStats() when $default != null:
return $default(_that.confirmed,_that.pending,_that.canceled,_that.previousConfirmed,_that.bars,_that.platformCounts,_that.topCustomers,_that.stores,_that.today,_that.thisMonth,_that.thisYear,_that.isFromCache);case _:
  return null;

}
}

}

/// @nodoc


class _ReservationStats extends ReservationStats {
  const _ReservationStats({required this.confirmed, required this.pending, required this.canceled, required this.previousConfirmed, required  List<StatsBar> bars, required  Map<ReservationPlatform, int> platformCounts, required  List<CustomerVisits> topCustomers, required  List<StoreStats> stores, required this.today, required this.thisMonth, required this.thisYear, required this.isFromCache}): _bars = bars,_platformCounts = platformCounts,_topCustomers = topCustomers,_stores = stores,super._();
  

@override final  ReservationTally confirmed;
@override final  ReservationTally pending;
@override final  ReservationTally canceled;
/// 지난 기간의 확정 예약. 전체 기간(년)은 비교할 기간이 없어, 서버에 닿지 못하면
/// 구할 수 없어 null이다
@override final  ReservationTally? previousConfirmed;
 final  List<StatsBar> _bars;
@override List<StatsBar> get bars {
  if (_bars is EqualUnmodifiableListView) return _bars;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_bars);
}

/// 플랫폼별 확정 예약 건수. 예약이 없는 플랫폼도 0으로 담는다
 final  Map<ReservationPlatform, int> _platformCounts;
/// 플랫폼별 확정 예약 건수. 예약이 없는 플랫폼도 0으로 담는다
@override Map<ReservationPlatform, int> get platformCounts {
  if (_platformCounts is EqualUnmodifiableMapView) return _platformCounts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_platformCounts);
}

/// 방문 횟수가 많은 순 상위 [topCustomerCount]명
 final  List<CustomerVisits> _topCustomers;
/// 방문 횟수가 많은 순 상위 [topCustomerCount]명
@override List<CustomerVisits> get topCustomers {
  if (_topCustomers is EqualUnmodifiableListView) return _topCustomers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_topCustomers);
}

/// 고른 점포 순서 그대로의 점포별 매출과 방문자
 final  List<StoreStats> _stores;
/// 고른 점포 순서 그대로의 점포별 매출과 방문자
@override List<StoreStats> get stores {
  if (_stores is EqualUnmodifiableListView) return _stores;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_stores);
}

/// 고른 기간과 무관하게 지금을 기준으로 한 확정 예약. 서버에 닿지 못하면 null이다
@override final  ReservationTally? today;
@override final  ReservationTally? thisMonth;
@override final  ReservationTally? thisYear;
/// 서버에 닿지 못해 기기에 저장된 예약으로 집계한 점포가 있는지. 이 기기에서 연 적
/// 없는 기간은 저장된 예약이 없거나 일부뿐이라 실제보다 적을 수 있다
@override final  bool isFromCache;

/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReservationStatsCopyWith<_ReservationStats> get copyWith => __$ReservationStatsCopyWithImpl<_ReservationStats>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReservationStats&&(identical(other.confirmed, confirmed) || other.confirmed == confirmed)&&(identical(other.pending, pending) || other.pending == pending)&&(identical(other.canceled, canceled) || other.canceled == canceled)&&(identical(other.previousConfirmed, previousConfirmed) || other.previousConfirmed == previousConfirmed)&&const DeepCollectionEquality().equals(other.bars, _bars)&&const DeepCollectionEquality().equals(other.platformCounts, _platformCounts)&&const DeepCollectionEquality().equals(other.topCustomers, _topCustomers)&&const DeepCollectionEquality().equals(other.stores, _stores)&&(identical(other.today, today) || other.today == today)&&(identical(other.thisMonth, thisMonth) || other.thisMonth == thisMonth)&&(identical(other.thisYear, thisYear) || other.thisYear == thisYear)&&(identical(other.isFromCache, isFromCache) || other.isFromCache == isFromCache));
}


@override
int get hashCode {
    return Object.hash(runtimeType,confirmed,pending,canceled,previousConfirmed,const DeepCollectionEquality().hash(_bars),const DeepCollectionEquality().hash(_platformCounts),const DeepCollectionEquality().hash(_topCustomers),const DeepCollectionEquality().hash(_stores),today,thisMonth,thisYear,isFromCache);
}

@override
String toString() {
    return 'ReservationStats(confirmed: $confirmed, pending: $pending, canceled: $canceled, previousConfirmed: $previousConfirmed, bars: $bars, platformCounts: $platformCounts, topCustomers: $topCustomers, stores: $stores, today: $today, thisMonth: $thisMonth, thisYear: $thisYear, isFromCache: $isFromCache)';
}


}

/// @nodoc
abstract mixin class _$ReservationStatsCopyWith<$Res> implements $ReservationStatsCopyWith<$Res> {
  factory _$ReservationStatsCopyWith(_ReservationStats value, $Res Function(_ReservationStats) _then) = __$ReservationStatsCopyWithImpl;
@override @useResult
$Res call({
 ReservationTally confirmed, ReservationTally pending, ReservationTally canceled, ReservationTally? previousConfirmed, List<StatsBar> bars, Map<ReservationPlatform, int> platformCounts, List<CustomerVisits> topCustomers, List<StoreStats> stores, ReservationTally? today, ReservationTally? thisMonth, ReservationTally? thisYear, bool isFromCache
});


@override $ReservationTallyCopyWith<$Res> get confirmed;@override $ReservationTallyCopyWith<$Res> get pending;@override $ReservationTallyCopyWith<$Res> get canceled;@override $ReservationTallyCopyWith<$Res>? get previousConfirmed;@override $ReservationTallyCopyWith<$Res>? get today;@override $ReservationTallyCopyWith<$Res>? get thisMonth;@override $ReservationTallyCopyWith<$Res>? get thisYear;

}
/// @nodoc
class __$ReservationStatsCopyWithImpl<$Res>
    implements _$ReservationStatsCopyWith<$Res> {
  __$ReservationStatsCopyWithImpl(this._self, this._then);

  final _ReservationStats _self;
  final $Res Function(_ReservationStats) _then;

/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? confirmed = null,Object? pending = null,Object? canceled = null,Object? previousConfirmed = freezed,Object? bars = null,Object? platformCounts = null,Object? topCustomers = null,Object? stores = null,Object? today = freezed,Object? thisMonth = freezed,Object? thisYear = freezed,Object? isFromCache = null,}) {
  return _then(_ReservationStats(
confirmed: null == confirmed ? _self.confirmed : confirmed // ignore: cast_nullable_to_non_nullable
as ReservationTally,pending: null == pending ? _self.pending : pending // ignore: cast_nullable_to_non_nullable
as ReservationTally,canceled: null == canceled ? _self.canceled : canceled // ignore: cast_nullable_to_non_nullable
as ReservationTally,previousConfirmed: freezed == previousConfirmed ? _self.previousConfirmed : previousConfirmed // ignore: cast_nullable_to_non_nullable
as ReservationTally?,bars: null == bars ? _self._bars : bars // ignore: cast_nullable_to_non_nullable
as List<StatsBar>,platformCounts: null == platformCounts ? _self._platformCounts : platformCounts // ignore: cast_nullable_to_non_nullable
as Map<ReservationPlatform, int>,topCustomers: null == topCustomers ? _self._topCustomers : topCustomers // ignore: cast_nullable_to_non_nullable
as List<CustomerVisits>,stores: null == stores ? _self._stores : stores // ignore: cast_nullable_to_non_nullable
as List<StoreStats>,today: freezed == today ? _self.today : today // ignore: cast_nullable_to_non_nullable
as ReservationTally?,thisMonth: freezed == thisMonth ? _self.thisMonth : thisMonth // ignore: cast_nullable_to_non_nullable
as ReservationTally?,thisYear: freezed == thisYear ? _self.thisYear : thisYear // ignore: cast_nullable_to_non_nullable
as ReservationTally?,isFromCache: null == isFromCache ? _self.isFromCache : isFromCache // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res> get confirmed {
  
  return $ReservationTallyCopyWith<$Res>(_self.confirmed, (value) {
    return _then(_self.copyWith(confirmed: value));
  });
}/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res> get pending {
  
  return $ReservationTallyCopyWith<$Res>(_self.pending, (value) {
    return _then(_self.copyWith(pending: value));
  });
}/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res> get canceled {
  
  return $ReservationTallyCopyWith<$Res>(_self.canceled, (value) {
    return _then(_self.copyWith(canceled: value));
  });
}/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res>? get previousConfirmed {
    if (_self.previousConfirmed == null) {
    return null;
  }

  return $ReservationTallyCopyWith<$Res>(_self.previousConfirmed!, (value) {
    return _then(_self.copyWith(previousConfirmed: value));
  });
}/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res>? get today {
    if (_self.today == null) {
    return null;
  }

  return $ReservationTallyCopyWith<$Res>(_self.today!, (value) {
    return _then(_self.copyWith(today: value));
  });
}/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res>? get thisMonth {
    if (_self.thisMonth == null) {
    return null;
  }

  return $ReservationTallyCopyWith<$Res>(_self.thisMonth!, (value) {
    return _then(_self.copyWith(thisMonth: value));
  });
}/// Create a copy of ReservationStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReservationTallyCopyWith<$Res>? get thisYear {
    if (_self.thisYear == null) {
    return null;
  }

  return $ReservationTallyCopyWith<$Res>(_self.thisYear!, (value) {
    return _then(_self.copyWith(thisYear: value));
  });
}
}

// dart format on
