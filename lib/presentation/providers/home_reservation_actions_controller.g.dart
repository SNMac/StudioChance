// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_reservation_actions_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(HomeReservationActionsController)
final homeReservationActionsControllerProvider =
    HomeReservationActionsControllerProvider._();

final class HomeReservationActionsControllerProvider
    extends $AsyncNotifierProvider<HomeReservationActionsController, void> {
  HomeReservationActionsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeReservationActionsControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeReservationActionsControllerHash();

  @$internal
  @override
  HomeReservationActionsController create() =>
      HomeReservationActionsController();
}

String _$homeReservationActionsControllerHash() =>
    r'54871e69e48f63d9f2c0dd328640cce0dee638e9';

abstract class _$HomeReservationActionsController extends $AsyncNotifier<void> {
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
