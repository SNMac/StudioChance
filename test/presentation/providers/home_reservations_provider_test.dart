import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/domain/use_cases/reservation_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/home_reservations_provider.dart';
import 'package:studio_chance/presentation/providers/home_store_filter_controller.dart';

import '../../helpers/fake_entities.dart';
import '../../helpers/mocks.dart';

/// 필터 상태를 고정한다. 필터가 아직 이전 사용자 정보로 계산돼 있어도
/// homeReservations가 스스로 승인 대기 점포를 거르는지 보기 위해 쓴다.
class _FixedStoreFilter extends HomeStoreFilterController {
  _FixedStoreFilter(this._ids);

  final Set<String> _ids;

  @override
  Set<String> build() => _ids;
}

void main() {
  late MockReservationUseCase mockUseCase;
  Exception? userError;
  final month = DateTime(2026, 5, 1);

  setUpAll(() {
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    mockUseCase = MockReservationUseCase();
    userError = null;
  });

  ProviderContainer createContainer({
    required MockReservationUseCase useCase,
    dynamic user,
    Set<String>? selectedStoreIds,
  }) {
    return ProviderContainer(
      overrides: [
        currentUserProvider.overrideWith((ref) async {
          if (userError case final error?) throw error;
          return user;
        }),
        reservationUseCaseProvider.overrideWith((ref) => useCase),
        if (selectedStoreIds != null)
          homeStoreFilterControllerProvider.overrideWith(
            () => _FixedStoreFilter(selectedStoreIds),
          ),
      ],
    );
  }

  /// autoDispose provider는 구독자가 없으면 즉시 dispose되므로
  /// listen으로 살아있게 유지한 뒤 future를 읽는다.
  Future<LoadedHomeReservations> readFuture(ProviderContainer container) async {
    final sub = container.listen(homeReservationsProvider(month), (_, _) {});
    addTearDown(sub.close);
    return container.read(homeReservationsProvider(month).future);
  }

  test('currentUser가 null이면 빈 목록을 반환하고 UseCase를 호출하지 않는다', () async {
    final container = createContainer(useCase: mockUseCase, user: null);
    addTearDown(container.dispose);

    final result = await readFuture(container);

    expect(result.reservations, isEmpty);
    verifyNever(
      () => mockUseCase.watchReservationsByDateRange(
        storeId: any(named: 'storeId'),
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    );
  });

  test('storeInfos가 비어있으면 빈 목록을 반환한다', () async {
    final userWithNoStores = fakeUser.copyWith(storeInfos: []);
    final container = createContainer(
      useCase: mockUseCase,
      user: userWithNoStores,
    );
    addTearDown(container.dispose);

    final result = await readFuture(container);

    expect(result.reservations, isEmpty);
  });

  test('조회 범위가 month의 1일부터 다음달 1일까지이다', () async {
    DateTime? capturedStart;
    DateTime? capturedEnd;

    when(
      () => mockUseCase.watchReservationsByDateRange(
        storeId: any(named: 'storeId'),
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    ).thenAnswer((invocation) {
      capturedStart = invocation.namedArguments[#start] as DateTime;
      capturedEnd = invocation.namedArguments[#end] as DateTime;
      return Stream.value(<Reservation>[]);
    });

    final container = createContainer(useCase: mockUseCase, user: fakeUser);
    addTearDown(container.dispose);

    await readFuture(container);

    expect(capturedStart, DateTime(2026, 5, 1));
    expect(capturedEnd, DateTime(2026, 6, 1));
  });

  test('복수 점포의 예약을 병합하여 반환한다', () async {
    final reservation1 = fakeReservation.copyWith(id: 'res-001');
    final reservation2 = fakeReservation.copyWith(id: 'res-002');

    when(
      () => mockUseCase.watchReservationsByDateRange(
        storeId: 'store-123',
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    ).thenAnswer((_) => Stream.value([reservation1]));

    when(
      () => mockUseCase.watchReservationsByDateRange(
        storeId: 'store-456',
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    ).thenAnswer((_) => Stream.value([reservation2]));

    final userWith2Stores = fakeUser.copyWith(
      storeInfos: [
        fakeUser.storeInfos.first,
        UserStoreInfo(
          id: 'store-456',
          name: '두번째점포',
          role: UserRole.admin,
          color: StoreColor.blue,
          memo: '',
        ),
      ],
    );

    final container = createContainer(
      useCase: mockUseCase,
      user: userWith2Stores,
    );
    addTearDown(container.dispose);

    final result = await readFuture(container);

    expect(result.reservations.length, 2);
    expect(
      result.reservations.map((r) => r.id),
      containsAll(['res-001', 'res-002']),
    );
  });

  // 신청자는 아직 멤버가 아니라 Rules가 예약 읽기를 거부한다(PERMISSION_DENIED).
  test('승인 대기 중인 점포의 예약은 구독하지 않는다', () async {
    when(
      () => mockUseCase.watchReservationsByDateRange(
        storeId: 'store-123',
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    ).thenAnswer((_) => Stream.value([fakeReservation]));

    final userWithPendingStore = fakeUser.copyWith(
      storeInfos: [
        fakeUser.storeInfos.first,
        UserStoreInfo(
          id: 'store-pending',
          name: '신청한점포',
          role: UserRole.staff,
          color: StoreColor.blue,
          memo: '',
          isPending: true,
        ),
      ],
    );

    final container = createContainer(
      useCase: mockUseCase,
      user: userWithPendingStore,
      // 필터는 승인 대기 점포를 이미 빼지만, 필터에 남아 있어도 구독하지 않아야 한다
      selectedStoreIds: {'store-123', 'store-pending'},
    );
    addTearDown(container.dispose);

    final result = await readFuture(container);

    expect(result.reservations.map((r) => r.id), [fakeReservation.id]);
    verifyNever(
      () => mockUseCase.watchReservationsByDateRange(
        storeId: 'store-pending',
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    );
  });

  test('한 점포 조회 실패 시 성공한 점포 결과만 포함한다', () async {
    when(
      () => mockUseCase.watchReservationsByDateRange(
        storeId: 'store-123',
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    ).thenAnswer((_) => Stream.value([fakeReservation]));

    when(
      () => mockUseCase.watchReservationsByDateRange(
        storeId: 'store-456',
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    ).thenAnswer((_) => Stream.error(Exception('네트워크 오류')));

    final userWith2Stores = fakeUser.copyWith(
      storeInfos: [
        fakeUser.storeInfos.first,
        UserStoreInfo(
          id: 'store-456',
          name: '두번째점포',
          role: UserRole.admin,
          color: StoreColor.blue,
          memo: '',
        ),
      ],
    );

    final container = createContainer(
      useCase: mockUseCase,
      user: userWith2Stores,
    );
    addTearDown(container.dispose);

    final result = await readFuture(container);

    expect(result.reservations.length, 1);
    expect(result.reservations.first.id, fakeReservation.id);
    expect(result.failedStoreIds, {'store-456'});
  });

  test('실패한 점포를 다시 불러오면 실패 목록에서 뺀다', () async {
    final reservations = StreamController<List<Reservation>>();
    addTearDown(reservations.close);
    when(
      () => mockUseCase.watchReservationsByDateRange(
        storeId: any(named: 'storeId'),
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    ).thenAnswer((_) => reservations.stream);
    final container = createContainer(useCase: mockUseCase, user: fakeUser);
    addTearDown(container.dispose);

    reservations.addError(Exception('읽을 수 없는 예약'));
    final failed = await readFuture(container);
    expect(failed.failedStoreIds, {'store-123'});

    reservations.add([fakeReservation]);
    await pumpEventQueue();
    final recovered = container.read(homeReservationsProvider(month)).value;
    expect(recovered?.failedStoreIds, isEmpty);
    expect(recovered?.reservations, [fakeReservation]);
  });

  test('사용자 정보를 다시 읽지 못해도 예약의 변경을 계속 받는다', () async {
    // 구독할 때마다 새 스트림을 준다. 다시 구독하면 마지막 것만 살아 있다
    final streams = <StreamController<List<Reservation>>>[];
    when(
      () => mockUseCase.watchReservationsByDateRange(
        storeId: any(named: 'storeId'),
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    ).thenAnswer((_) {
      final controller = StreamController<List<Reservation>>()..add([]);
      addTearDown(controller.close);
      streams.add(controller);
      return controller.stream;
    });
    final container = createContainer(useCase: mockUseCase, user: fakeUser);
    addTearDown(container.dispose);
    await readFuture(container);

    userError = UserNetworkException(message: '오프라인');
    container.invalidate(currentUserProvider);
    await pumpEventQueue();
    expect(container.read(currentUserProvider).hasError, isTrue);
    expect(streams.last.hasListener, isTrue);
    streams.last.add([fakeReservation]);
    await pumpEventQueue();

    expect(
      container.read(homeReservationsProvider(month)).value?.reservations,
      [fakeReservation],
    );
  });

  // 시간을 건너뛰려고 testWidgets를 쓴다
  testWidgets('작성자를 읽다가 네트워크가 끊겨도 이전 구독을 끊고 다시 연결한다', (tester) async {
    final streams = <StreamController<List<Reservation>>>[];
    when(
      () => mockUseCase.watchReservationsByDateRange(
        storeId: any(named: 'storeId'),
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    ).thenAnswer((_) {
      final controller = StreamController<List<Reservation>>();
      streams.add(controller);
      return controller.stream;
    });
    final container = createContainer(useCase: mockUseCase, user: fakeUser);
    container.listen(homeReservationsProvider(month), (_, _) {});
    LoadedHomeReservations? loaded() =>
        container.read(homeReservationsProvider(month)).value;
    await tester.pump();

    for (var failures = 1; failures <= 2; failures++) {
      // Repository의 조회 오류는 예약 스트림을 끝내지 않는다
      streams.last.addError(UserNetworkException(message: '오프라인'));
      await tester.pump();
      expect(loaded()?.failedStoreIds, {'store-123'});

      await tester.pump(const Duration(seconds: 5));
      expect(streams, hasLength(failures + 1));
      expect(streams.where((s) => s.hasListener), [streams.last]);
    }

    streams.last.add([fakeReservation]);
    await tester.pump();
    expect(loaded()?.failedStoreIds, isEmpty);
    expect(loaded()?.reservations, [fakeReservation]);

    container.dispose();
    await tester.pump();
  });
}
