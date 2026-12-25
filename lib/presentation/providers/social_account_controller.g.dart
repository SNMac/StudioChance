// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'social_account_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 현재 계정에 연동된 소셜 계정(로그인 방법)
///
/// 스트림이 아니라 한 번 읽는 값이다. firebase_auth는 연동 직후 `userChanges()` 이벤트를
/// 보내지 않으므로, [SocialAccountController]가 연동·해제를 마치면 다시 읽게 한다.
/// Firestore의 `authProviders`는 로그인할 때만 갱신되어 쓰지 않는다

@ProviderFor(linkedProviders)
final linkedProvidersProvider = LinkedProvidersProvider._();

/// 현재 계정에 연동된 소셜 계정(로그인 방법)
///
/// 스트림이 아니라 한 번 읽는 값이다. firebase_auth는 연동 직후 `userChanges()` 이벤트를
/// 보내지 않으므로, [SocialAccountController]가 연동·해제를 마치면 다시 읽게 한다.
/// Firestore의 `authProviders`는 로그인할 때만 갱신되어 쓰지 않는다

final class LinkedProvidersProvider
    extends
        $FunctionalProvider<
          List<SocialProvider>,
          List<SocialProvider>,
          List<SocialProvider>
        >
    with $Provider<List<SocialProvider>> {
  /// 현재 계정에 연동된 소셜 계정(로그인 방법)
  ///
  /// 스트림이 아니라 한 번 읽는 값이다. firebase_auth는 연동 직후 `userChanges()` 이벤트를
  /// 보내지 않으므로, [SocialAccountController]가 연동·해제를 마치면 다시 읽게 한다.
  /// Firestore의 `authProviders`는 로그인할 때만 갱신되어 쓰지 않는다
  LinkedProvidersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'linkedProvidersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$linkedProvidersHash();

  @$internal
  @override
  $ProviderElement<List<SocialProvider>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<SocialProvider> create(Ref ref) {
    return linkedProviders(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<SocialProvider> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<SocialProvider>>(value),
    );
  }
}

String _$linkedProvidersHash() => r'1766023010babb6195ab415f3e1a06ee73b05fab';

/// 소셜 계정 연동·해제를 UseCase에 위임한다. (CLAUDE.md "Presentation → Domain 접근 규칙")
///
/// 성공하면 true를 돌려준다. 실패는 [state]의 [AsyncError]를 마이페이지가 듣고 알린다.

@ProviderFor(SocialAccountController)
final socialAccountControllerProvider = SocialAccountControllerProvider._();

/// 소셜 계정 연동·해제를 UseCase에 위임한다. (CLAUDE.md "Presentation → Domain 접근 규칙")
///
/// 성공하면 true를 돌려준다. 실패는 [state]의 [AsyncError]를 마이페이지가 듣고 알린다.
final class SocialAccountControllerProvider
    extends $AsyncNotifierProvider<SocialAccountController, void> {
  /// 소셜 계정 연동·해제를 UseCase에 위임한다. (CLAUDE.md "Presentation → Domain 접근 규칙")
  ///
  /// 성공하면 true를 돌려준다. 실패는 [state]의 [AsyncError]를 마이페이지가 듣고 알린다.
  SocialAccountControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'socialAccountControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$socialAccountControllerHash();

  @$internal
  @override
  SocialAccountController create() => SocialAccountController();
}

String _$socialAccountControllerHash() =>
    r'7fd213ddfefcfb2abee87858bad3e95dc87afe25';

/// 소셜 계정 연동·해제를 UseCase에 위임한다. (CLAUDE.md "Presentation → Domain 접근 규칙")
///
/// 성공하면 true를 돌려준다. 실패는 [state]의 [AsyncError]를 마이페이지가 듣고 알린다.

abstract class _$SocialAccountController extends $AsyncNotifier<void> {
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
