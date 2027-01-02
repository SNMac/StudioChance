import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/exceptions/reservation_exceptions.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/use_cases/reservation_use_case.dart';
import 'package:studio_chance/domain/use_cases/reservation_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/home_calendar_controller.dart';
import 'package:studio_chance/presentation/providers/home_store_filter_controller.dart';

part 'home_reservations_provider.g.dart';

/// 불러온 예약과 불러오지 못한 점포. 실패한 점포의 예약은 [reservations]에 없거나 실패하기 전의
/// 것이라, 알리지 않으면 예약이 없는 것처럼 보인다
typedef LoadedHomeReservations = ({
  List<Reservation> reservations,
  Set<String> failedStoreIds,
});

/// 현재 사용자가 접근 가능한 점포 중 필터에서 선택된 점포의 [month] 기간 예약을
/// 실시간으로 병합하여 스트림으로 반환한다.
///
/// - [month]와 겹치는 예약을 모두 넣는다. 여러 달에 걸친 예약은 걸친 달마다 들어 있다
/// - 각 점포의 Firestore 변경을 직접 구독 → fetch 없이 즉시 반영
/// - 네트워크 에러 발생 시 5초 후 재연결 시도
/// - 그 외 에러(권한 거부 등)는 재연결하지 않는다
/// - 불러오지 못한 점포는 [LoadedHomeReservations.failedStoreIds]에 넣고 나머지 점포만 보여준다
/// - 필터/사용자 변경 시 provider 재실행으로 새 구독 세트 생성
@riverpod
Stream<LoadedHomeReservations> homeReservations(
  Ref ref,
  DateTime month,
) async* {
  final user = await watchLatestUser(ref);

  if (user == null || user.memberStoreInfos.isEmpty) {
    yield (reservations: [], failedStoreIds: {});
    return;
  }

  final selectedIds = ref.watch(homeStoreFilterControllerProvider);
  final storeIds = user.memberStoreInfos
      .map((info) => info.id)
      .where((id) => selectedIds.contains(id))
      .toList();

  if (storeIds.isEmpty) {
    yield (reservations: [], failedStoreIds: {});
    return;
  }

  final useCase = ref.watch(reservationUseCaseProvider);
  final start = DateTime(month.year, month.month, 1);
  final end = DateTime(month.year, month.month + 1, 1);

  yield* _buildMergedStream(
    ref: ref,
    storeIds: storeIds,
    useCase: useCase,
    start: start,
    end: end,
  );
}

/// 홈 달력에 보이는 날짜의 달마다 예약을 불러오지 못한 점포. 불러오는 중인 달은 들어 있지 않다.
/// 월간 캘린더를 펼쳤으면 거기서 보고 있는 달도 넣는다.
///
/// 달력은 앞뒤 달도 미리 불러온다. 그 달의 실패까지 넣으면 보지도 않은 달을 먼저 알리게 된다
@riverpod
Map<DateTime, Set<String>> visibleReservationFailures(Ref ref) {
  final (firstMonth, lastMonth, monthlyMonth) = ref.watch(
    homeCalendarControllerProvider.select((s) {
      final first = s.selectedStartDate;
      final last = DateTime(
        first.year,
        first.month,
        first.day + threeDayVisibleColumnCount - 1,
      );
      return (
        DateTime(first.year, first.month),
        DateTime(last.year, last.month),
        s.isMonthlyCalendarVisible ? s.displayedMonth : null,
      );
    }),
  );
  return {
    for (final month in {firstMonth, lastMonth, ?monthlyMonth})
      if (ref.watch(homeReservationsProvider(month)) case AsyncValue(
        isLoading: false,
        :final value?,
      ))
        month: value.failedStoreIds,
  };
}

/// 여러 점포의 예약 스트림을 단일 스트림으로 병합한다.
///
/// - 모든 점포가 최소 1회 응답한 후 첫 방출
/// - 이후 어느 점포든 변경 시 즉시 방출
/// - 네트워크 에러 발생 시 5초 후 재연결
Stream<LoadedHomeReservations> _buildMergedStream({
  required Ref ref,
  required List<String> storeIds,
  required ReservationUseCase useCase,
  required DateTime start,
  required DateTime end,
}) {
  // 점포별 최신 예약 목록 (초기값 빈 목록)
  final latestByStore = <String, List<Reservation>>{
    for (final id in storeIds) id: [],
  };
  // 첫 방출은 모든 점포가 최소 1회 응답한 후에만 수행
  final respondedStores = <String>{};
  final failedStores = <String>{};
  final controller = StreamController<LoadedHomeReservations>();
  // 점포별 구독 Map — 에러 후 재연결 시 새 구독으로 교체
  final subscriptionByStore = <String, StreamSubscription<List<Reservation>>>{};

  void emitIfReady() {
    if (respondedStores.length == storeIds.length && !controller.isClosed) {
      controller.add((
        reservations: [for (final list in latestByStore.values) ...list],
        failedStoreIds: {...failedStores},
      ));
    }
  }

  void connectStore(String id) {
    subscriptionByStore[id] = useCase
        .watchReservationsByDateRange(storeId: id, start: start, end: end)
        .listen(
          (reservations) {
            latestByStore[id] = reservations;
            failedStores.remove(id);
            respondedStores.add(id);
            emitIfReady();
          },
          onError: (Object e) {
            // 이 점포는 가진 데이터(처음이면 빈 목록) 그대로 두고 나머지 점포 결과를 방출
            failedStores.add(id);
            respondedStores.add(id);
            emitIfReady();
            // 네트워크 에러만 재연결, 그 외(권한 거부·파싱 오류 등)는 재연결하지 않는다.
            // 예약에 붙일 점포 항목과 작성자를 읽다가 끊기면 UserNetworkException이 온다
            final willReconnect =
                (e is ReservationNetworkException ||
                    e is UserNetworkException) &&
                !controller.isClosed;
            Logger().w(
              '예약 실시간 조회 끊김 — storeId: $id, 재연결: $willReconnect',
              error: e,
            );
            if (willReconnect) {
              // 점포 항목·작성자 조회의 에러는 예약 구독을 끝내지 않는다. 그대로 두면 다시
              // 연결할 때마다 구독이 쌓인다
              subscriptionByStore.remove(id)?.cancel();
              Future.delayed(const Duration(seconds: 5), () {
                if (!controller.isClosed) connectStore(id);
              });
            }
          },
        );
  }

  for (final id in storeIds) {
    connectStore(id);
  }

  ref.onDispose(() {
    for (final sub in subscriptionByStore.values) {
      sub.cancel();
    }
    controller.close();
  });

  return controller.stream;
}
