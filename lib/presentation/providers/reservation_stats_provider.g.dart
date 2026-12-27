// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reservation_stats_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 고른 기간과 점포의 예약 통계. 탭을 떠나도 버리지 않으며, 다시 들어올 때 화면이 새로
/// 불러오게 한다

@ProviderFor(reservationStats)
final reservationStatsProvider = ReservationStatsProvider._();

/// 고른 기간과 점포의 예약 통계. 탭을 떠나도 버리지 않으며, 다시 들어올 때 화면이 새로
/// 불러오게 한다

final class ReservationStatsProvider
    extends
        $FunctionalProvider<
          AsyncValue<LoadedReservationStats>,
          LoadedReservationStats,
          FutureOr<LoadedReservationStats>
        >
    with
        $FutureModifier<LoadedReservationStats>,
        $FutureProvider<LoadedReservationStats> {
  /// 고른 기간과 점포의 예약 통계. 탭을 떠나도 버리지 않으며, 다시 들어올 때 화면이 새로
  /// 불러오게 한다
  ReservationStatsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'reservationStatsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reservationStatsHash();

  @$internal
  @override
  $FutureProviderElement<LoadedReservationStats> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<LoadedReservationStats> create(Ref ref) {
    return reservationStats(ref);
  }
}

String _$reservationStatsHash() => r'0c99abf4aefe424e51f4eba2614e72d2fd0fdadf';
