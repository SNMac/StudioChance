// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reservation_stats_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 고른 기간과 점포의 예약 통계

@ProviderFor(reservationStats)
final reservationStatsProvider = ReservationStatsProvider._();

/// 고른 기간과 점포의 예약 통계

final class ReservationStatsProvider
    extends
        $FunctionalProvider<
          AsyncValue<ReservationStats>,
          ReservationStats,
          FutureOr<ReservationStats>
        >
    with $FutureModifier<ReservationStats>, $FutureProvider<ReservationStats> {
  /// 고른 기간과 점포의 예약 통계
  ReservationStatsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'reservationStatsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reservationStatsHash();

  @$internal
  @override
  $FutureProviderElement<ReservationStats> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ReservationStats> create(Ref ref) {
    return reservationStats(ref);
  }
}

String _$reservationStatsHash() => r'daa9190e7bf326e27c7405e672f22e6d4ab0d7e3';
