// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'store_detail_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 점포가 없거나 읽을 권한이 없으면(추방 등) null이다. Rules가 없는 문서도 권한 없음으로 거부해 둘을
/// 구분할 수 없다. 그 밖의 실패는 오류로 던진다
///
/// 화면에서는 `value`와 `hasError`로 읽는다 (docs/ui-patterns.md "불러오지 못했을 때")

@ProviderFor(storeDetail)
final storeDetailProvider = StoreDetailFamily._();

/// 점포가 없거나 읽을 권한이 없으면(추방 등) null이다. Rules가 없는 문서도 권한 없음으로 거부해 둘을
/// 구분할 수 없다. 그 밖의 실패는 오류로 던진다
///
/// 화면에서는 `value`와 `hasError`로 읽는다 (docs/ui-patterns.md "불러오지 못했을 때")

final class StoreDetailProvider
    extends $FunctionalProvider<AsyncValue<Store?>, Store?, FutureOr<Store?>>
    with $FutureModifier<Store?>, $FutureProvider<Store?> {
  /// 점포가 없거나 읽을 권한이 없으면(추방 등) null이다. Rules가 없는 문서도 권한 없음으로 거부해 둘을
  /// 구분할 수 없다. 그 밖의 실패는 오류로 던진다
  ///
  /// 화면에서는 `value`와 `hasError`로 읽는다 (docs/ui-patterns.md "불러오지 못했을 때")
  StoreDetailProvider._({
    required StoreDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: _retryNetworkError,
         name: r'storeDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$storeDetailHash();

  @override
  String toString() {
    return r'storeDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Store?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Store?> create(Ref ref) {
    final argument = this.argument as String;
    return storeDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is StoreDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$storeDetailHash() => r'4e66a2d994a9266f5fadec2d16218798b71f356d';

/// 점포가 없거나 읽을 권한이 없으면(추방 등) null이다. Rules가 없는 문서도 권한 없음으로 거부해 둘을
/// 구분할 수 없다. 그 밖의 실패는 오류로 던진다
///
/// 화면에서는 `value`와 `hasError`로 읽는다 (docs/ui-patterns.md "불러오지 못했을 때")

final class StoreDetailFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Store?>, String> {
  StoreDetailFamily._()
    : super(
        retry: _retryNetworkError,
        name: r'storeDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 점포가 없거나 읽을 권한이 없으면(추방 등) null이다. Rules가 없는 문서도 권한 없음으로 거부해 둘을
  /// 구분할 수 없다. 그 밖의 실패는 오류로 던진다
  ///
  /// 화면에서는 `value`와 `hasError`로 읽는다 (docs/ui-patterns.md "불러오지 못했을 때")

  StoreDetailProvider call(String storeId) =>
      StoreDetailProvider._(argument: storeId, from: this);

  @override
  String toString() => r'storeDetailProvider';
}
