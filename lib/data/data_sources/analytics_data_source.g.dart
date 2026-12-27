// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'analytics_data_source.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(analyticsDataSource)
final analyticsDataSourceProvider = AnalyticsDataSourceProvider._();

final class AnalyticsDataSourceProvider
    extends
        $FunctionalProvider<
          AnalyticsDataSource,
          AnalyticsDataSource,
          AnalyticsDataSource
        >
    with $Provider<AnalyticsDataSource> {
  AnalyticsDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'analyticsDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$analyticsDataSourceHash();

  @$internal
  @override
  $ProviderElement<AnalyticsDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AnalyticsDataSource create(Ref ref) {
    return analyticsDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AnalyticsDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AnalyticsDataSource>(value),
    );
  }
}

String _$analyticsDataSourceHash() =>
    r'a17274c72ec2f8255a30af32474c1a79373f070e';
