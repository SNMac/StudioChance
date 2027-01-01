// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'consent_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 동의의 저장·철회를 UseCase에 위임한다 (ADR-0010, ADR-0011)

@ProviderFor(ConsentController)
final consentControllerProvider = ConsentControllerProvider._();

/// 동의의 저장·철회를 UseCase에 위임한다 (ADR-0010, ADR-0011)
final class ConsentControllerProvider
    extends $AsyncNotifierProvider<ConsentController, void> {
  /// 동의의 저장·철회를 UseCase에 위임한다 (ADR-0010, ADR-0011)
  ConsentControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'consentControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$consentControllerHash();

  @$internal
  @override
  ConsentController create() => ConsentController();
}

String _$consentControllerHash() => r'35b8f03e1b4dccdc823cda7874a8fe3a05ef3e6b';

/// 동의의 저장·철회를 UseCase에 위임한다 (ADR-0010, ADR-0011)

abstract class _$ConsentController extends $AsyncNotifier<void> {
  FutureOr<void> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
