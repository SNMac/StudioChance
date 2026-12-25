// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'stats_period.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$StatsPeriod {

 StatsPeriodUnit get unit; int get year;/// 단위가 일일 때만 범위에 쓴다. 단위를 월·년으로 바꿨다가 돌아와도 고른 달이
/// 남도록 다른 단위에서도 유지한다
 int get month;
/// Create a copy of StatsPeriod
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StatsPeriodCopyWith<StatsPeriod> get copyWith => _$StatsPeriodCopyWithImpl<StatsPeriod>(this as StatsPeriod, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as StatsPeriod;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StatsPeriod&&(identical(other.unit, _this.unit) || other.unit == _this.unit)&&(identical(other.year, _this.year) || other.year == _this.year)&&(identical(other.month, _this.month) || other.month == _this.month));
}


@override
int get hashCode {
  final _this = this as StatsPeriod;
  return Object.hash(runtimeType,_this.unit,_this.year,_this.month);
}

@override
String toString() {
  final _this = this as StatsPeriod;
  return 'StatsPeriod(unit: ${_this.unit}, year: ${_this.year}, month: ${_this.month})';
}


}

/// @nodoc
abstract mixin class $StatsPeriodCopyWith<$Res>  {
  factory $StatsPeriodCopyWith(StatsPeriod value, $Res Function(StatsPeriod) _then) = _$StatsPeriodCopyWithImpl;
@useResult
$Res call({
 StatsPeriodUnit unit, int year, int month
});




}
/// @nodoc
class _$StatsPeriodCopyWithImpl<$Res>
    implements $StatsPeriodCopyWith<$Res> {
  _$StatsPeriodCopyWithImpl(this._self, this._then);

  final StatsPeriod _self;
  final $Res Function(StatsPeriod) _then;

/// Create a copy of StatsPeriod
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? unit = null,Object? year = null,Object? month = null,}) {
  return _then(StatsPeriod(
unit: null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as StatsPeriodUnit,year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int,month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [StatsPeriod].
extension StatsPeriodPatterns on StatsPeriod {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StatsPeriod value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StatsPeriod() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StatsPeriod value)  $default,){
final _that = this;
switch (_that) {
case _StatsPeriod():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StatsPeriod value)?  $default,){
final _that = this;
switch (_that) {
case _StatsPeriod() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( StatsPeriodUnit unit,  int year,  int month)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StatsPeriod() when $default != null:
return $default(_that.unit,_that.year,_that.month);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( StatsPeriodUnit unit,  int year,  int month)  $default,) {final _that = this;
switch (_that) {
case _StatsPeriod():
return $default(_that.unit,_that.year,_that.month);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( StatsPeriodUnit unit,  int year,  int month)?  $default,) {final _that = this;
switch (_that) {
case _StatsPeriod() when $default != null:
return $default(_that.unit,_that.year,_that.month);case _:
  return null;

}
}

}

/// @nodoc


class _StatsPeriod extends StatsPeriod {
  const _StatsPeriod({required this.unit, required this.year, required this.month}): super._();
  

@override final  StatsPeriodUnit unit;
@override final  int year;
/// 단위가 일일 때만 범위에 쓴다. 단위를 월·년으로 바꿨다가 돌아와도 고른 달이
/// 남도록 다른 단위에서도 유지한다
@override final  int month;

/// Create a copy of StatsPeriod
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StatsPeriodCopyWith<_StatsPeriod> get copyWith => __$StatsPeriodCopyWithImpl<_StatsPeriod>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StatsPeriod&&(identical(other.unit, unit) || other.unit == unit)&&(identical(other.year, year) || other.year == year)&&(identical(other.month, month) || other.month == month));
}


@override
int get hashCode {
    return Object.hash(runtimeType,unit,year,month);
}

@override
String toString() {
    return 'StatsPeriod(unit: $unit, year: $year, month: $month)';
}


}

/// @nodoc
abstract mixin class _$StatsPeriodCopyWith<$Res> implements $StatsPeriodCopyWith<$Res> {
  factory _$StatsPeriodCopyWith(_StatsPeriod value, $Res Function(_StatsPeriod) _then) = __$StatsPeriodCopyWithImpl;
@override @useResult
$Res call({
 StatsPeriodUnit unit, int year, int month
});




}
/// @nodoc
class __$StatsPeriodCopyWithImpl<$Res>
    implements _$StatsPeriodCopyWith<$Res> {
  __$StatsPeriodCopyWithImpl(this._self, this._then);

  final _StatsPeriod _self;
  final $Res Function(_StatsPeriod) _then;

/// Create a copy of StatsPeriod
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? unit = null,Object? year = null,Object? month = null,}) {
  return _then(_StatsPeriod(
unit: null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as StatsPeriodUnit,year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int,month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
