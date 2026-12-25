// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stats_period_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 예약 통계에서 고른 기간. 올해의 월별로 시작한다

@ProviderFor(StatsPeriodController)
final statsPeriodControllerProvider = StatsPeriodControllerProvider._();

/// 예약 통계에서 고른 기간. 올해의 월별로 시작한다
final class StatsPeriodControllerProvider
    extends $NotifierProvider<StatsPeriodController, StatsPeriod> {
  /// 예약 통계에서 고른 기간. 올해의 월별로 시작한다
  StatsPeriodControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'statsPeriodControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$statsPeriodControllerHash();

  @$internal
  @override
  StatsPeriodController create() => StatsPeriodController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StatsPeriod value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StatsPeriod>(value),
    );
  }
}

String _$statsPeriodControllerHash() =>
    r'df6181c73b0975ad30ace1b9ca83f8ba25398147';

/// 예약 통계에서 고른 기간. 올해의 월별로 시작한다

abstract class _$StatsPeriodController extends $Notifier<StatsPeriod> {
  StatsPeriod build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<StatsPeriod, StatsPeriod>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<StatsPeriod, StatsPeriod>,
              StatsPeriod,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
