// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reservation_stats_use_case_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(reservationStatsUseCase)
final reservationStatsUseCaseProvider = ReservationStatsUseCaseProvider._();

final class ReservationStatsUseCaseProvider
    extends
        $FunctionalProvider<
          ReservationStatsUseCase,
          ReservationStatsUseCase,
          ReservationStatsUseCase
        >
    with $Provider<ReservationStatsUseCase> {
  ReservationStatsUseCaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reservationStatsUseCaseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reservationStatsUseCaseHash();

  @$internal
  @override
  $ProviderElement<ReservationStatsUseCase> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ReservationStatsUseCase create(Ref ref) {
    return reservationStatsUseCase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReservationStatsUseCase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReservationStatsUseCase>(value),
    );
  }
}

String _$reservationStatsUseCaseHash() =>
    r'4ff476db970d026aa202e15f2262078e7b027a05';
