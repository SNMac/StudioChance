// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'consent_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 스크린샷 전송 동의와 사용 데이터 수집 동의의 저장·철회를 UseCase에 위임한다 (ADR-0010)

@ProviderFor(ConsentController)
final consentControllerProvider = ConsentControllerProvider._();

/// 스크린샷 전송 동의와 사용 데이터 수집 동의의 저장·철회를 UseCase에 위임한다 (ADR-0010)
final class ConsentControllerProvider
    extends $AsyncNotifierProvider<ConsentController, void> {
  /// 스크린샷 전송 동의와 사용 데이터 수집 동의의 저장·철회를 UseCase에 위임한다 (ADR-0010)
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

String _$consentControllerHash() => r'af16fca6682dbf0352e9e09be4b76da7bb958314';

/// 스크린샷 전송 동의와 사용 데이터 수집 동의의 저장·철회를 UseCase에 위임한다 (ADR-0010)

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
