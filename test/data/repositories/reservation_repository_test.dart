import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/exceptions/reservation_exceptions.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/data/models/reservation_model.dart';
import 'package:studio_chance/data/models/user_model.dart';
import 'package:studio_chance/data/repositories/reservation_repository_impl.dart';
import 'package:studio_chance/common/enums/payment_method.dart';
import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/domain/entities/reservation.dart';

import '../../helpers/fake_data.dart';
import '../../helpers/either_expectations.dart';
import '../../helpers/mocks.dart';

void main() {
  late ReservationRepositoryImpl repository;
  late MockReservationDataSource mockReservationDs;
  late MockUserDataSource mockUserDs;

  setUpAll(() {
    registerFallbackValue(FakeReservationModel());
    registerFallbackValue((ReservationModel _) => true);
  });

  setUp(() {
    mockReservationDs = MockReservationDataSource();
    mockUserDs = MockUserDataSource();
    repository = ReservationRepositoryImpl(
      reservationDataSource: mockReservationDs,
      userDataSource: mockUserDs,
    );
  });

  // =========================================================================
  // createReservation
  // =========================================================================

  group('createReservation', () {
    test('DataSource 반환 모델로 엔티티를 생성하여 right로 반환한다', () async {
      // 넘긴 예약을 그대로 돌려주는 것과 구분되도록 다른 값을 둔다
      when(() => mockReservationDs.createReservation(any())).thenAnswer(
        (_) async => fakeReservationModel.copyWith(
          id: 'res-created',
          customerName: '저장된 이름',
        ),
      );

      final result = await repository.createReservation(
        reservation: fakeReservation,
      );

      final reservation = expectRight(result);
      expect(reservation.id, 'res-created');
      expect(reservation.customerName, '저장된 이름');
    });

    test('DataSource 실패 시 left(exception)를 반환한다', () async {
      when(() => mockReservationDs.createReservation(any()))
          .thenThrow(Exception('Firestore 오류'));

      final result = await repository.createReservation(
        reservation: fakeReservation,
      );

      expectLeft(result);
    });
  });

  // =========================================================================
  // getReservation
  // =========================================================================

  // 기다리는 쪽이 없는 오류는 Crashlytics에 치명 오류로 남는다. 테스트에서는 실패가 된다
  test('점포 항목과 작성자 조회가 모두 실패해도 처리되지 않은 오류를 남기지 않는다', () async {
    when(() => mockReservationDs.getReservation(any(), any()))
        .thenAnswer((_) async => fakeReservationModel);
    when(() => mockUserDs.getStoreInfo(any(), any())).thenAnswer(
      (_) => Future.delayed(
        const Duration(milliseconds: 1),
        () => throw UserNetworkException(message: '점포 항목'),
      ),
    );
    when(() => mockUserDs.getUserProfile(any()))
        .thenAnswer((_) async => throw UserNetworkException(message: '작성자'));

    final result = await repository.getReservation(
      storeId: 'store-123',
      reservationId: 'res-001',
      currentUid: 'user-123',
    );

    expect(expectLeft(result), isA<UserNetworkException>());
    await pumpEventQueue();
  });

  // =========================================================================
  // getOverlappingReservations
  // =========================================================================

  group('getOverlappingReservations', () {
    final start = DateTime(2026, 5, 1, 10);
    final end = DateTime(2026, 5, 1, 12);

    test('겹치는 예약을 엔티티로 반환한다', () async {
      when(
        () => mockReservationDs.getOverlappingReservations(
          'store-123',
          start,
          end,
        ),
      ).thenAnswer((_) async => [fakeReservationModel]);
      when(() => mockUserDs.getStoreInfo('user-123', 'store-123'))
          .thenAnswer((_) async => fakeUserModel.storeById['store-123']);
      when(() => mockUserDs.getUserProfile('user-123'))
          .thenAnswer((_) async => fakeUserModel);

      final result = await repository.getOverlappingReservations(
        storeId: 'store-123',
        currentUid: 'user-123',
        start: start,
        end: end,
      );

      expect(expectRight(result).map((r) => r.id), [fakeReservationModel.id]);
    });

    // 겹치는 예약이 없는 것으로 보이면 경고 없이 저장된다
    test('조회하지 못하면 빈 목록이 아니라 left를 반환한다', () async {
      when(
        () => mockReservationDs.getOverlappingReservations(any(), any(), any()),
      ).thenThrow(ReservationNetworkException(message: '오프라인'));

      final result = await repository.getOverlappingReservations(
        storeId: 'store-123',
        currentUid: 'user-123',
        start: start,
        end: end,
      );

      expect(expectLeft(result), isA<ReservationNetworkException>());
    });
  });

  // =========================================================================
  // updateReservation
  // =========================================================================

  group('updateReservation', () {
    test('올바른 storeId와 reservationId로 DataSource를 호출한다', () async {
      when(
        () => mockReservationDs.updateReservation(
          any(),
          any(),
          any(),
          canOverwrite: any(named: 'canOverwrite'),
        ),
      ).thenAnswer((_) async {});

      final result = await repository.updateReservation(
        original: fakeReservation,
        reservation: fakeReservation,
      );

      expectRight(result);
      verify(
        () => mockReservationDs.updateReservation(
          fakeReservation.storeSummary.id,
          fakeReservation.id,
          any(),
          canOverwrite: any(named: 'canOverwrite'),
        ),
      ).called(1);
    });

    test('DataSource 실패 시 left(exception)를 반환한다', () async {
      when(
        () => mockReservationDs.updateReservation(
          any(),
          any(),
          any(),
          canOverwrite: any(named: 'canOverwrite'),
        ),
      ).thenThrow(Exception('업데이트 실패'));

      final result = await repository.updateReservation(
        original: fakeReservation,
        reservation: fakeReservation,
      );

      expectLeft(result);
    });
  });

  // =========================================================================
  // moveReservation
  // =========================================================================

  group('moveReservation', () {
    final inOldStore = fakeReservation.copyWith(
      storeSummary: fakeReservation.storeSummary.copyWith(id: 'store-old'),
    );

    When<Future<void>> stubMove() => when(
      () => mockReservationDs.moveReservation(
        any(),
        any(),
        canOverwrite: any(named: 'canOverwrite'),
      ),
    );

    test('원래 점포 id와 이동할 점포·작성자가 담긴 모델로 DataSource를 호출한다', () async {
      stubMove().thenAnswer((_) async {});

      final result = await repository.moveReservation(
        original: inOldStore,
        reservation: fakeReservation,
      );

      expectRight(result);
      final model =
          verify(
                () => mockReservationDs.moveReservation(
                  'store-old',
                  captureAny(),
                  canOverwrite: any(named: 'canOverwrite'),
                ),
              ).captured.single
              as ReservationModel;
      expect(model.id, fakeReservation.id);
      expect(model.storeId, fakeReservation.storeSummary.id);
      expect(model.writerId, fakeReservation.writer.user.id);
      expect(model.writerRole, fakeReservation.writer.role);
    });

    test('DataSource 실패 시 left(exception)를 반환한다', () async {
      stubMove().thenThrow(Exception('이동 실패'));

      final result = await repository.moveReservation(
        original: inOldStore,
        reservation: fakeReservation,
      );

      expectLeft(result);
    });
  });

  // =========================================================================
  // 다른 멤버가 먼저 고친 예약
  // =========================================================================

  group('저장된 예약에 덮어써도 되는지', () {
    final original = fakeReservation;
    final edited = original.copyWith(memo: '내가 고친 메모');
    final movedAndEdited = edited.copyWith(
      storeSummary: edited.storeSummary.copyWith(id: 'store-new'),
    );

    /// 예약을 고치거나 옮길 때 DataSource에 넘긴 판단
    Future<bool Function(ReservationModel current)> judgementOf(
      Reservation reservation,
    ) async {
      late bool Function(ReservationModel current) judgement;
      Future<void> capture(Invocation invocation) async {
        judgement =
            invocation.namedArguments[#canOverwrite]
                as bool Function(ReservationModel current);
      }

      when(
        () => mockReservationDs.updateReservation(
          any(),
          any(),
          any(),
          canOverwrite: any(named: 'canOverwrite'),
        ),
      ).thenAnswer(capture);
      when(
        () => mockReservationDs.moveReservation(
          any(),
          any(),
          canOverwrite: any(named: 'canOverwrite'),
        ),
      ).thenAnswer(capture);
      expectRight(
        reservation.storeSummary.id == original.storeSummary.id
            ? await repository.updateReservation(
                original: original,
                reservation: reservation,
              )
            : await repository.moveReservation(
                original: original,
                reservation: reservation,
              ),
      );
      return judgement;
    }

    ReservationModel saved(Reservation reservation) =>
        ReservationModel.fromEntity(reservation);

    for (final (name, reservation) in [
      ('수정', edited),
      ('점포 이동', movedAndEdited),
    ]) {
      test('$name: 창을 열 때와 같으면 덮어쓴다', () async {
        final canOverwrite = await judgementOf(reservation);

        expect(canOverwrite(saved(original)), true);
      });

      test('$name: 다른 멤버가 고쳤으면 덮어쓰지 않는다', () async {
        final canOverwrite = await judgementOf(reservation);

        for (final changed in [
          original.copyWith(status: ReservationStatus.canceled),
          original.copyWith(customerName: '김영희'),
          original.copyWith(headCount: original.headCount + 1),
          original.copyWith(customerPhone: '01099998888'),
          original.copyWith(memo: '다른 멤버가 고친 메모'),
          original.copyWith(isAllDay: !original.isAllDay),
          original.copyWith(
            startTime: original.startTime.subtract(const Duration(hours: 1)),
          ),
          original.copyWith(
            endTime: original.endTime.add(const Duration(hours: 1)),
          ),
          original.copyWith(platform: ReservationPlatform.yanolja),
          original.copyWith(paymentMethod: PaymentMethod.onSite),
          original.copyWith(priceAdjustment: original.priceAdjustment + 1000),
          original.copyWith(spaceOptionId: 'other-space'),
        ]) {
          expect(canOverwrite(saved(changed)), false, reason: '$changed');
        }
      });

      // 요금은 저장할 때 서버의 요금표로 다시 계산하므로 달라져도 사라지는 내용이 없다. 비교하면
      // 한 창에서 두 번 저장할 때 화면과 서버의 계산 결과가 달라 충돌로 잘못 판정한다
      test('$name: 계산한 요금만 다르면 덮어쓴다', () async {
        final canOverwrite = await judgementOf(reservation);

        expect(
          canOverwrite(
            saved(
              original.copyWith(
                calculatedPrice: original.calculatedPrice + 1000,
                totalPrice: original.totalPrice + 1000,
                holidayDates: ['2026-05-01'],
              ),
            ),
          ),
          true,
        );
      });

      // 서버에는 저장됐는데 응답만 받지 못해 다시 저장하는 경우
      test('$name: 이미 같은 내용이 저장되어 있으면 덮어쓴다', () async {
        final canOverwrite = await judgementOf(reservation);

        expect(canOverwrite(saved(edited)), true);
      });
    }
  });

  // =========================================================================
  // deleteReservation
  // =========================================================================

  group('deleteReservation', () {
    test('올바른 storeId와 reservationId로 DataSource를 호출한다', () async {
      when(() => mockReservationDs.deleteReservation(any(), any()))
          .thenAnswer((_) async {});

      final result = await repository.deleteReservation(
        storeId: 'store-123',
        reservationId: 'res-001',
      );

      expectRight(result);
      verify(() => mockReservationDs.deleteReservation('store-123', 'res-001'))
          .called(1);
    });

    test('DataSource 실패 시 left(exception)를 반환한다', () async {
      when(() => mockReservationDs.deleteReservation(any(), any()))
          .thenThrow(Exception('삭제 실패'));

      final result = await repository.deleteReservation(
        storeId: 'store-123',
        reservationId: 'res-001',
      );

      expectLeft(result);
    });
  });

  // =========================================================================
  // watchReservationsByDateRange
  // =========================================================================

  group('watchReservationsByDateRange', () {
    /// [events]를 차례로 보내는 구독. 작성자는 [writers]에서 찾는다
    Stream<List<Reservation>> watch(
      List<List<ReservationModel>> events, {
      required Map<String, UserModel?> writers,
    }) {
      when(
        () =>
            mockReservationDs.watchReservationsByDateRange(any(), any(), any()),
      ).thenAnswer((_) => Stream.fromIterable(events));
      when(() => mockUserDs.getStoreInfo('user-123', 'store-123'))
          .thenAnswer((_) async => fakeUserModel.storeById['store-123']);
      for (final MapEntry(key: uid, value: writer) in writers.entries) {
        when(() => mockUserDs.getUserProfile(uid))
            .thenAnswer((_) async => writer);
      }

      return repository.watchReservationsByDateRange(
        storeId: 'store-123',
        currentUid: 'user-123',
        start: DateTime(2026, 5, 1),
        end: DateTime(2026, 5, 31),
      );
    }

    test('내 점포 항목은 스트림 구독 중 최초 1회만 조회된다', () async {
      final results = await watch(
        [
          [fakeReservationModel],
          [fakeReservationModel],
        ],
        writers: {'user-123': fakeUserModel},
      ).toList();

      expect(results.length, 2);
      verify(() => mockUserDs.getStoreInfo('user-123', 'store-123')).called(1);
    });

    test('점포 색상은 내 점포 항목에서, 작성자 역할은 예약에서 가져온다', () async {
      // 내 점포 항목의 역할(관리자)과 다르게 둔다
      final result = await watch(
        [
          [fakeReservationModel.copyWith(writerRole: UserRole.staff)],
        ],
        writers: {'user-123': fakeUserModel},
      ).first;

      expect(
        result.single.storeSummary.color,
        fakeUserModel.storeById['store-123']!.color,
      );
      expect(result.single.writer.role, UserRole.staff);
    });

    // 계정을 삭제해도 예약은 점포에 남는다 (ADR-0005)
    test('작성자가 삭제된 계정이면 남은 닉네임으로 채운다', () async {
      final result = await watch(
        [
          [fakeReservationModel.copyWith(writerId: 'deleted-uid')],
        ],
        writers: {
          'deleted-uid': UserModel.deleted(
            id: 'deleted-uid',
            nickname: '떠난 직원',
          ),
        },
      ).first;

      final writer = result.single.writer.user;
      expect(writer.isDeleted, true);
      expect(writer.nickname, '떠난 직원');
    });

    // 건너뛰면 캘린더에서 예약이 사라진다
    test('작성자 문서가 없는 예약도 건너뛰지 않고 삭제된 계정으로 채운다', () async {
      final missingWriterModel = fakeReservationModel.copyWith(
        id: 'res-missing-writer',
        writerId: 'ghost-uid',
      );

      final result = await watch(
        [
          [fakeReservationModel, missingWriterModel],
        ],
        writers: {'user-123': fakeUserModel, 'ghost-uid': null},
      ).first;

      expect(result.map((r) => r.id), ['res-001', 'res-missing-writer']);
      expect(result.last.writer.user.isDeleted, true);
    });

    // 계정을 삭제한 뒤 다른 기기에 남은 세션이 앱을 켜면 닉네임 없는 문서가 다시 만들어진다
    test('작성자 문서에 닉네임이 없으면 삭제된 계정으로 채운다', () async {
      final result = await watch(
        [
          [fakeReservationModel.copyWith(writerId: 'recreated-uid')],
        ],
        writers: {'recreated-uid': UserModel.profile(id: 'recreated-uid')},
      ).first;

      expect(result.single.writer.user.isDeleted, true);
    });
  });
}
