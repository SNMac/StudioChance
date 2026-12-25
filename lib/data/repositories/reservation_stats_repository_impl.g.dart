// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reservation_stats_repository_impl.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(reservationStatsRepository)
final reservationStatsRepositoryProvider =
    ReservationStatsRepositoryProvider._();

final class ReservationStatsRepositoryProvider
    extends
        $FunctionalProvider<
          ReservationStatsRepository,
          ReservationStatsRepository,
          ReservationStatsRepository
        >
    with $Provider<ReservationStatsRepository> {
  ReservationStatsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reservationStatsRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reservationStatsRepositoryHash();

  @$internal
  @override
  $ProviderElement<ReservationStatsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ReservationStatsRepository create(Ref ref) {
    return reservationStatsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReservationStatsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReservationStatsRepository>(value),
    );
  }
}

String _$reservationStatsRepositoryHash() =>
    r'796ef855d62267fce772bc9d99d7d69b70f1356d';
