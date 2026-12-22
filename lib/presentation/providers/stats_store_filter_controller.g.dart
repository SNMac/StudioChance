// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stats_store_filter_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 예약 통계에서 뺀 점포 ID 집합.
///
/// 홈 필터와 달리 저장하지 않아 통계를 열 때마다 전체 점포로 시작한다. 전에 해제한
/// 점포가 빠진 채 매출이 적게 보이는 것을 막기 위해서다.
///
/// 고른 점포가 아니라 뺀 점포를 가진다. 통계를 보는 도중 사용자 정보가 갱신돼도(멤버
/// 구성 변화 알림 등) 다시 만들어지지 않아 해제한 점포가 그대로 빠져 있다.

@ProviderFor(StatsStoreFilterController)
final statsStoreFilterControllerProvider =
    StatsStoreFilterControllerProvider._();

/// 예약 통계에서 뺀 점포 ID 집합.
///
/// 홈 필터와 달리 저장하지 않아 통계를 열 때마다 전체 점포로 시작한다. 전에 해제한
/// 점포가 빠진 채 매출이 적게 보이는 것을 막기 위해서다.
///
/// 고른 점포가 아니라 뺀 점포를 가진다. 통계를 보는 도중 사용자 정보가 갱신돼도(멤버
/// 구성 변화 알림 등) 다시 만들어지지 않아 해제한 점포가 그대로 빠져 있다.
final class StatsStoreFilterControllerProvider
    extends $NotifierProvider<StatsStoreFilterController, Set<String>> {
  /// 예약 통계에서 뺀 점포 ID 집합.
  ///
  /// 홈 필터와 달리 저장하지 않아 통계를 열 때마다 전체 점포로 시작한다. 전에 해제한
  /// 점포가 빠진 채 매출이 적게 보이는 것을 막기 위해서다.
  ///
  /// 고른 점포가 아니라 뺀 점포를 가진다. 통계를 보는 도중 사용자 정보가 갱신돼도(멤버
  /// 구성 변화 알림 등) 다시 만들어지지 않아 해제한 점포가 그대로 빠져 있다.
  StatsStoreFilterControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'statsStoreFilterControllerProvider',
        isAutoDispose: true,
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
    r'98472d6aa08c65c480e89c8bdb04c9ab6316d3c0';

/// 예약 통계에서 뺀 점포 ID 집합.
///
/// 홈 필터와 달리 저장하지 않아 통계를 열 때마다 전체 점포로 시작한다. 전에 해제한
/// 점포가 빠진 채 매출이 적게 보이는 것을 막기 위해서다.
///
/// 고른 점포가 아니라 뺀 점포를 가진다. 통계를 보는 도중 사용자 정보가 갱신돼도(멤버
/// 구성 변화 알림 등) 다시 만들어지지 않아 해제한 점포가 그대로 빠져 있다.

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
        isAutoDispose: true,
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
    r'7e616e9f9ca3654d22bd195c26fe99b08351547e';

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
        isAutoDispose: true,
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

String _$_memberStoreIdsHash() => r'bac9f5a5f7990449fed207fb2479879f7bb5df01';
