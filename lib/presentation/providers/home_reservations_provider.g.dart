// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_reservations_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 현재 사용자가 접근 가능한 점포 중 필터에서 선택된 점포의 [month] 기간 예약을
/// 실시간으로 병합하여 스트림으로 반환한다.
///
/// - [month]와 겹치는 예약을 모두 넣는다. 여러 달에 걸친 예약은 걸친 달마다 들어 있다
/// - 각 점포의 Firestore 변경을 직접 구독 → fetch 없이 즉시 반영
/// - 네트워크 에러 발생 시 5초 후 재연결 시도
/// - 그 외 에러(권한 거부 등)는 재연결하지 않는다
/// - 불러오지 못한 점포는 [LoadedHomeReservations.failedStoreIds]에 넣고 나머지 점포만 보여준다
/// - 필터/사용자 변경 시 provider 재실행으로 새 구독 세트 생성

@ProviderFor(homeReservations)
final homeReservationsProvider = HomeReservationsFamily._();

/// 현재 사용자가 접근 가능한 점포 중 필터에서 선택된 점포의 [month] 기간 예약을
/// 실시간으로 병합하여 스트림으로 반환한다.
///
/// - [month]와 겹치는 예약을 모두 넣는다. 여러 달에 걸친 예약은 걸친 달마다 들어 있다
/// - 각 점포의 Firestore 변경을 직접 구독 → fetch 없이 즉시 반영
/// - 네트워크 에러 발생 시 5초 후 재연결 시도
/// - 그 외 에러(권한 거부 등)는 재연결하지 않는다
/// - 불러오지 못한 점포는 [LoadedHomeReservations.failedStoreIds]에 넣고 나머지 점포만 보여준다
/// - 필터/사용자 변경 시 provider 재실행으로 새 구독 세트 생성

final class HomeReservationsProvider
    extends
        $FunctionalProvider<
          AsyncValue<LoadedHomeReservations>,
          LoadedHomeReservations,
          Stream<LoadedHomeReservations>
        >
    with
        $FutureModifier<LoadedHomeReservations>,
        $StreamProvider<LoadedHomeReservations> {
  /// 현재 사용자가 접근 가능한 점포 중 필터에서 선택된 점포의 [month] 기간 예약을
  /// 실시간으로 병합하여 스트림으로 반환한다.
  ///
  /// - [month]와 겹치는 예약을 모두 넣는다. 여러 달에 걸친 예약은 걸친 달마다 들어 있다
  /// - 각 점포의 Firestore 변경을 직접 구독 → fetch 없이 즉시 반영
  /// - 네트워크 에러 발생 시 5초 후 재연결 시도
  /// - 그 외 에러(권한 거부 등)는 재연결하지 않는다
  /// - 불러오지 못한 점포는 [LoadedHomeReservations.failedStoreIds]에 넣고 나머지 점포만 보여준다
  /// - 필터/사용자 변경 시 provider 재실행으로 새 구독 세트 생성
  HomeReservationsProvider._({
    required HomeReservationsFamily super.from,
    required DateTime super.argument,
  }) : super(
         retry: null,
         name: r'homeReservationsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$homeReservationsHash();

  @override
  String toString() {
    return r'homeReservationsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<LoadedHomeReservations> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<LoadedHomeReservations> create(Ref ref) {
    final argument = this.argument as DateTime;
    return homeReservations(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is HomeReservationsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$homeReservationsHash() => r'a14f7dc0c82df828897a023509aa468713b784b1';

/// 현재 사용자가 접근 가능한 점포 중 필터에서 선택된 점포의 [month] 기간 예약을
/// 실시간으로 병합하여 스트림으로 반환한다.
///
/// - [month]와 겹치는 예약을 모두 넣는다. 여러 달에 걸친 예약은 걸친 달마다 들어 있다
/// - 각 점포의 Firestore 변경을 직접 구독 → fetch 없이 즉시 반영
/// - 네트워크 에러 발생 시 5초 후 재연결 시도
/// - 그 외 에러(권한 거부 등)는 재연결하지 않는다
/// - 불러오지 못한 점포는 [LoadedHomeReservations.failedStoreIds]에 넣고 나머지 점포만 보여준다
/// - 필터/사용자 변경 시 provider 재실행으로 새 구독 세트 생성

final class HomeReservationsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<LoadedHomeReservations>, DateTime> {
  HomeReservationsFamily._()
    : super(
        retry: null,
        name: r'homeReservationsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 현재 사용자가 접근 가능한 점포 중 필터에서 선택된 점포의 [month] 기간 예약을
  /// 실시간으로 병합하여 스트림으로 반환한다.
  ///
  /// - [month]와 겹치는 예약을 모두 넣는다. 여러 달에 걸친 예약은 걸친 달마다 들어 있다
  /// - 각 점포의 Firestore 변경을 직접 구독 → fetch 없이 즉시 반영
  /// - 네트워크 에러 발생 시 5초 후 재연결 시도
  /// - 그 외 에러(권한 거부 등)는 재연결하지 않는다
  /// - 불러오지 못한 점포는 [LoadedHomeReservations.failedStoreIds]에 넣고 나머지 점포만 보여준다
  /// - 필터/사용자 변경 시 provider 재실행으로 새 구독 세트 생성

  HomeReservationsProvider call(DateTime month) =>
      HomeReservationsProvider._(argument: month, from: this);

  @override
  String toString() => r'homeReservationsProvider';
}

/// 홈 달력에 보이는 날짜의 달마다 예약을 불러오지 못한 점포. 불러오는 중인 달은 들어 있지 않다.
/// 월간 캘린더를 펼쳤으면 거기서 보고 있는 달도 넣는다.
///
/// 달력은 앞뒤 달도 미리 불러온다. 그 달의 실패까지 넣으면 보지도 않은 달을 먼저 알리게 된다

@ProviderFor(visibleReservationFailures)
final visibleReservationFailuresProvider =
    VisibleReservationFailuresProvider._();

/// 홈 달력에 보이는 날짜의 달마다 예약을 불러오지 못한 점포. 불러오는 중인 달은 들어 있지 않다.
/// 월간 캘린더를 펼쳤으면 거기서 보고 있는 달도 넣는다.
///
/// 달력은 앞뒤 달도 미리 불러온다. 그 달의 실패까지 넣으면 보지도 않은 달을 먼저 알리게 된다

final class VisibleReservationFailuresProvider
    extends
        $FunctionalProvider<
          Map<DateTime, Set<String>>,
          Map<DateTime, Set<String>>,
          Map<DateTime, Set<String>>
        >
    with $Provider<Map<DateTime, Set<String>>> {
  /// 홈 달력에 보이는 날짜의 달마다 예약을 불러오지 못한 점포. 불러오는 중인 달은 들어 있지 않다.
  /// 월간 캘린더를 펼쳤으면 거기서 보고 있는 달도 넣는다.
  ///
  /// 달력은 앞뒤 달도 미리 불러온다. 그 달의 실패까지 넣으면 보지도 않은 달을 먼저 알리게 된다
  VisibleReservationFailuresProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'visibleReservationFailuresProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$visibleReservationFailuresHash();

  @$internal
  @override
  $ProviderElement<Map<DateTime, Set<String>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Map<DateTime, Set<String>> create(Ref ref) {
    return visibleReservationFailures(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<DateTime, Set<String>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<DateTime, Set<String>>>(value),
    );
  }
}

String _$visibleReservationFailuresHash() =>
    r'e9249a4b0a1800eb7eab5a2ccc0539de0b231ce2';
