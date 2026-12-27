// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'crash_context.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 실제 구현은 Firebase를 초기화하는 bootstrap.dart가 넣는다. 테스트에서는 아무것도 하지 않는다

@ProviderFor(crashContext)
final crashContextProvider = CrashContextProvider._();

/// 실제 구현은 Firebase를 초기화하는 bootstrap.dart가 넣는다. 테스트에서는 아무것도 하지 않는다

final class CrashContextProvider
    extends $FunctionalProvider<CrashContext, CrashContext, CrashContext>
    with $Provider<CrashContext> {
  /// 실제 구현은 Firebase를 초기화하는 bootstrap.dart가 넣는다. 테스트에서는 아무것도 하지 않는다
  CrashContextProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'crashContextProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$crashContextHash();

  @$internal
  @override
  $ProviderElement<CrashContext> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CrashContext create(Ref ref) {
    return crashContext(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CrashContext value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CrashContext>(value),
    );
  }
}

String _$crashContextHash() => r'29f4a498cdda49e062af72431d756a4fd8d341a5';
