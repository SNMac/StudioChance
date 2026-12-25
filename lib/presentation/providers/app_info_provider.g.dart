// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_info_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 앱 이름·버전·빌드 번호

@ProviderFor(packageInfo)
final packageInfoProvider = PackageInfoProvider._();

/// 앱 이름·버전·빌드 번호

final class PackageInfoProvider
    extends
        $FunctionalProvider<
          AsyncValue<PackageInfo>,
          PackageInfo,
          FutureOr<PackageInfo>
        >
    with $FutureModifier<PackageInfo>, $FutureProvider<PackageInfo> {
  /// 앱 이름·버전·빌드 번호
  PackageInfoProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'packageInfoProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$packageInfoHash();

  @$internal
  @override
  $FutureProviderElement<PackageInfo> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PackageInfo> create(Ref ref) {
    return packageInfo(ref);
  }
}

String _$packageInfoHash() => r'854bbb0e381edfdddbd736229351d6cc918a2ad1';

/// 문의 메일에 채우는 기기 정보

@ProviderFor(deviceSummary)
final deviceSummaryProvider = DeviceSummaryProvider._();

/// 문의 메일에 채우는 기기 정보

final class DeviceSummaryProvider
    extends
        $FunctionalProvider<
          AsyncValue<DeviceSummary>,
          DeviceSummary,
          FutureOr<DeviceSummary>
        >
    with $FutureModifier<DeviceSummary>, $FutureProvider<DeviceSummary> {
  /// 문의 메일에 채우는 기기 정보
  DeviceSummaryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceSummaryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceSummaryHash();

  @$internal
  @override
  $FutureProviderElement<DeviceSummary> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DeviceSummary> create(Ref ref) {
    return deviceSummary(ref);
  }
}

String _$deviceSummaryHash() => r'5975028e69d801d08bd6f3eba9c6baf63c08c51e';
