// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'consent_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 스크린샷 전송 동의와 사용 데이터 수집 동의의 저장·철회를 UseCase에 위임한다 (ADR-0010)
///
/// autoDispose라 저장하는 동안 구독하는 곳이 있어야 한다. 화면은 [state]를 watch하거나 listen한다.

@ProviderFor(ConsentController)
final consentControllerProvider = ConsentControllerProvider._();

/// 스크린샷 전송 동의와 사용 데이터 수집 동의의 저장·철회를 UseCase에 위임한다 (ADR-0010)
///
/// autoDispose라 저장하는 동안 구독하는 곳이 있어야 한다. 화면은 [state]를 watch하거나 listen한다.
final class ConsentControllerProvider
    extends $AsyncNotifierProvider<ConsentController, void> {
  /// 스크린샷 전송 동의와 사용 데이터 수집 동의의 저장·철회를 UseCase에 위임한다 (ADR-0010)
  ///
  /// autoDispose라 저장하는 동안 구독하는 곳이 있어야 한다. 화면은 [state]를 watch하거나 listen한다.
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

String _$consentControllerHash() => r'46c1877a935b3be130e1cc79c1ff6f8db4a0c8a9';

/// 스크린샷 전송 동의와 사용 데이터 수집 동의의 저장·철회를 UseCase에 위임한다 (ADR-0010)
///
/// autoDispose라 저장하는 동안 구독하는 곳이 있어야 한다. 화면은 [state]를 watch하거나 listen한다.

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
