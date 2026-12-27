// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'consent_sync_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 다른 기기에서 바꾼 동의를 이 기기에도 바로 반영한다 (ADR-0010).
/// `MyApp`이 앱 생명주기 동안 유지한다
///
/// 앱은 사용자 정보를 다시 읽을 때만 동의를 알게 되므로, 지켜보지 않으면 다른 기기에서
/// 철회해도 켜져 있던 이 기기는 이전 동의대로 모으고 보낸다.

@ProviderFor(ConsentSyncController)
final consentSyncControllerProvider = ConsentSyncControllerProvider._();

/// 다른 기기에서 바꾼 동의를 이 기기에도 바로 반영한다 (ADR-0010).
/// `MyApp`이 앱 생명주기 동안 유지한다
///
/// 앱은 사용자 정보를 다시 읽을 때만 동의를 알게 되므로, 지켜보지 않으면 다른 기기에서
/// 철회해도 켜져 있던 이 기기는 이전 동의대로 모으고 보낸다.
final class ConsentSyncControllerProvider
    extends $NotifierProvider<ConsentSyncController, void> {
  /// 다른 기기에서 바꾼 동의를 이 기기에도 바로 반영한다 (ADR-0010).
  /// `MyApp`이 앱 생명주기 동안 유지한다
  ///
  /// 앱은 사용자 정보를 다시 읽을 때만 동의를 알게 되므로, 지켜보지 않으면 다른 기기에서
  /// 철회해도 켜져 있던 이 기기는 이전 동의대로 모으고 보낸다.
  ConsentSyncControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'consentSyncControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$consentSyncControllerHash();

  @$internal
  @override
  ConsentSyncController create() => ConsentSyncController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$consentSyncControllerHash() =>
    r'7df67e8a6f69a18857561890a6e35a64f2012c9f';

/// 다른 기기에서 바꾼 동의를 이 기기에도 바로 반영한다 (ADR-0010).
/// `MyApp`이 앱 생명주기 동안 유지한다
///
/// 앱은 사용자 정보를 다시 읽을 때만 동의를 알게 되므로, 지켜보지 않으면 다른 기기에서
/// 철회해도 켜져 있던 이 기기는 이전 동의대로 모으고 보낸다.

abstract class _$ConsentSyncController extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
