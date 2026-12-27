// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'usage_data_collection_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 이 기기의 사용 데이터 수집을 로그인한 계정의 동의에 맞춘다 (ADR-0010).
/// 로그아웃하면 끈다. `MyApp`이 앱 생명주기 동안 유지한다

@ProviderFor(UsageDataCollectionController)
final usageDataCollectionControllerProvider =
    UsageDataCollectionControllerProvider._();

/// 이 기기의 사용 데이터 수집을 로그인한 계정의 동의에 맞춘다 (ADR-0010).
/// 로그아웃하면 끈다. `MyApp`이 앱 생명주기 동안 유지한다
final class UsageDataCollectionControllerProvider
    extends $AsyncNotifierProvider<UsageDataCollectionController, void> {
  /// 이 기기의 사용 데이터 수집을 로그인한 계정의 동의에 맞춘다 (ADR-0010).
  /// 로그아웃하면 끈다. `MyApp`이 앱 생명주기 동안 유지한다
  UsageDataCollectionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'usageDataCollectionControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$usageDataCollectionControllerHash();

  @$internal
  @override
  UsageDataCollectionController create() => UsageDataCollectionController();
}

String _$usageDataCollectionControllerHash() =>
    r'97bfccceeb934c2c44b8b6a7f6da83d6c21673a0';

/// 이 기기의 사용 데이터 수집을 로그인한 계정의 동의에 맞춘다 (ADR-0010).
/// 로그아웃하면 끈다. `MyApp`이 앱 생명주기 동안 유지한다

abstract class _$UsageDataCollectionController extends $AsyncNotifier<void> {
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
