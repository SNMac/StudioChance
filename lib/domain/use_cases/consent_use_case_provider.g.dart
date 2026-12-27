// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'consent_use_case_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 수집을 켜고 끈 순서를 기억하므로 앱에서 하나만 쓴다

@ProviderFor(consentUseCase)
final consentUseCaseProvider = ConsentUseCaseProvider._();

/// 수집을 켜고 끈 순서를 기억하므로 앱에서 하나만 쓴다

final class ConsentUseCaseProvider
    extends $FunctionalProvider<ConsentUseCase, ConsentUseCase, ConsentUseCase>
    with $Provider<ConsentUseCase> {
  /// 수집을 켜고 끈 순서를 기억하므로 앱에서 하나만 쓴다
  ConsentUseCaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'consentUseCaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$consentUseCaseHash();

  @$internal
  @override
  $ProviderElement<ConsentUseCase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ConsentUseCase create(Ref ref) {
    return consentUseCase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ConsentUseCase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ConsentUseCase>(value),
    );
  }
}

String _$consentUseCaseHash() => r'42acec1b666937eac870a81c05b3f656b2e85ff3';
