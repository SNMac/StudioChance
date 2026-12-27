// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'consent_use_case_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(consentUseCase)
final consentUseCaseProvider = ConsentUseCaseProvider._();

final class ConsentUseCaseProvider
    extends $FunctionalProvider<ConsentUseCase, ConsentUseCase, ConsentUseCase>
    with $Provider<ConsentUseCase> {
  ConsentUseCaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'consentUseCaseProvider',
        isAutoDispose: true,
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

String _$consentUseCaseHash() => r'e9559830ca663ce2c7eb06d82da3c7fb82b93962';
