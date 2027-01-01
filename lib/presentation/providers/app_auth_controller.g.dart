// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_auth_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 로그인한 사용자의 정보. 로그인하지 않았으면 null이다
///
/// 화면에서는 `asData`가 아니라 `value`로 읽는다. 다시 읽지 못하면 오류가 되어 `asData`는 null이지만
/// `value`에는 마지막으로 읽은 정보가 남는다. Provider에서 기다릴 때는 [watchLatestUser]를 쓴다

@ProviderFor(currentUser)
final currentUserProvider = CurrentUserProvider._();

/// 로그인한 사용자의 정보. 로그인하지 않았으면 null이다
///
/// 화면에서는 `asData`가 아니라 `value`로 읽는다. 다시 읽지 못하면 오류가 되어 `asData`는 null이지만
/// `value`에는 마지막으로 읽은 정보가 남는다. Provider에서 기다릴 때는 [watchLatestUser]를 쓴다

final class CurrentUserProvider
    extends $FunctionalProvider<AsyncValue<User?>, User?, FutureOr<User?>>
    with $FutureModifier<User?>, $FutureProvider<User?> {
  /// 로그인한 사용자의 정보. 로그인하지 않았으면 null이다
  ///
  /// 화면에서는 `asData`가 아니라 `value`로 읽는다. 다시 읽지 못하면 오류가 되어 `asData`는 null이지만
  /// `value`에는 마지막으로 읽은 정보가 남는다. Provider에서 기다릴 때는 [watchLatestUser]를 쓴다
  CurrentUserProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentUserProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentUserHash();

  @$internal
  @override
  $FutureProviderElement<User?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<User?> create(Ref ref) {
    return currentUser(ref);
  }
}

String _$currentUserHash() => r'2aa2820f97c346332b20d1966e12153f7ac98816';

@ProviderFor(AppAuthController)
final appAuthControllerProvider = AppAuthControllerProvider._();

final class AppAuthControllerProvider
    extends $AsyncNotifierProvider<AppAuthController, AppStatus> {
  AppAuthControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appAuthControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appAuthControllerHash();

  @$internal
  @override
  AppAuthController create() => AppAuthController();
}

String _$appAuthControllerHash() => r'b852aa00118b43e97882154ccc2e365d95657ed1';

abstract class _$AppAuthController extends $AsyncNotifier<AppStatus> {
  FutureOr<AppStatus> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<AppStatus>, AppStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<AppStatus>, AppStatus>,
              AsyncValue<AppStatus>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
