// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stats_store_filter_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 예약 통계에서 뺀 점포 ID 집합.
///
/// 탭을 떠나도 유지하지만, 홈 필터와 달리 저장하지 않아 앱을 새로 켜거나 계정을 바꾸면
/// 전체 점포로 시작한다. 전에 해제한 점포가 빠진 채 매출이 적게 보이는 것을 막기 위해서다.
///
/// 고른 점포가 아니라 뺀 점포를 가진다. 사용자 정보가 갱신돼도(멤버 구성 변화 알림 등)
/// 같은 계정이면 다시 만들어지지 않아 해제한 점포가 그대로 빠져 있다.

@ProviderFor(StatsStoreFilterController)
final statsStoreFilterControllerProvider =
    StatsStoreFilterControllerProvider._();

/// 예약 통계에서 뺀 점포 ID 집합.
///
/// 탭을 떠나도 유지하지만, 홈 필터와 달리 저장하지 않아 앱을 새로 켜거나 계정을 바꾸면
/// 전체 점포로 시작한다. 전에 해제한 점포가 빠진 채 매출이 적게 보이는 것을 막기 위해서다.
///
/// 고른 점포가 아니라 뺀 점포를 가진다. 사용자 정보가 갱신돼도(멤버 구성 변화 알림 등)
/// 같은 계정이면 다시 만들어지지 않아 해제한 점포가 그대로 빠져 있다.
final class StatsStoreFilterControllerProvider
    extends $NotifierProvider<StatsStoreFilterController, Set<String>> {
  /// 예약 통계에서 뺀 점포 ID 집합.
  ///
  /// 탭을 떠나도 유지하지만, 홈 필터와 달리 저장하지 않아 앱을 새로 켜거나 계정을 바꾸면
  /// 전체 점포로 시작한다. 전에 해제한 점포가 빠진 채 매출이 적게 보이는 것을 막기 위해서다.
  ///
  /// 고른 점포가 아니라 뺀 점포를 가진다. 사용자 정보가 갱신돼도(멤버 구성 변화 알림 등)
  /// 같은 계정이면 다시 만들어지지 않아 해제한 점포가 그대로 빠져 있다.
  StatsStoreFilterControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'statsStoreFilterControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$statsStoreFilterControllerHash();

  @$internal
  @override
  StatsStoreFilterController create() => StatsStoreFilterController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$statsStoreFilterControllerHash() =>
    r'c411ba0c65edc059b76c49493b04c54065b04416';

/// 예약 통계에서 뺀 점포 ID 집합.
///
/// 탭을 떠나도 유지하지만, 홈 필터와 달리 저장하지 않아 앱을 새로 켜거나 계정을 바꾸면
/// 전체 점포로 시작한다. 전에 해제한 점포가 빠진 채 매출이 적게 보이는 것을 막기 위해서다.
///
/// 고른 점포가 아니라 뺀 점포를 가진다. 사용자 정보가 갱신돼도(멤버 구성 변화 알림 등)
/// 같은 계정이면 다시 만들어지지 않아 해제한 점포가 그대로 빠져 있다.

abstract class _$StatsStoreFilterController extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 예약 통계에 넣을 점포 ID 집합

@ProviderFor(statsSelectedStoreIds)
final statsSelectedStoreIdsProvider = StatsSelectedStoreIdsProvider._();

/// 예약 통계에 넣을 점포 ID 집합

final class StatsSelectedStoreIdsProvider
    extends $FunctionalProvider<Set<String>, Set<String>, Set<String>>
    with $Provider<Set<String>> {
  /// 예약 통계에 넣을 점포 ID 집합
  StatsSelectedStoreIdsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'statsSelectedStoreIdsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$statsSelectedStoreIdsHash();

  @$internal
  @override
  $ProviderElement<Set<String>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Set<String> create(Ref ref) {
    return statsSelectedStoreIds(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$statsSelectedStoreIdsHash() =>
    r'0e1c57f41f644736a4be8ebbeef6dff70d1f4b78';

/// 예약 통계에서 뺀 점포가 있는지

@ProviderFor(isStatsStoreFiltered)
final isStatsStoreFilteredProvider = IsStatsStoreFilteredProvider._();

/// 예약 통계에서 뺀 점포가 있는지

final class IsStatsStoreFilteredProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// 예약 통계에서 뺀 점포가 있는지
  IsStatsStoreFilteredProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isStatsStoreFilteredProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isStatsStoreFilteredHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return isStatsStoreFiltered(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isStatsStoreFilteredHash() =>
    r'f0820b2d63235057206858c31d9d20881cd44e40';

@ProviderFor(_memberStoreIds)
final _memberStoreIdsProvider = _MemberStoreIdsProvider._();

final class _MemberStoreIdsProvider
    extends $FunctionalProvider<List<String>, List<String>, List<String>>
    with $Provider<List<String>> {
  _MemberStoreIdsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'_memberStoreIdsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$_memberStoreIdsHash();

  @$internal
  @override
  $ProviderElement<List<String>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<String> create(Ref ref) {
    return _memberStoreIds(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$_memberStoreIdsHash() => r'89f034b73725ce98a5dff2e09e53000ef1848c6b';
