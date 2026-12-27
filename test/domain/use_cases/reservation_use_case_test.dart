import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/exceptions/auth_exceptions.dart';
import 'package:studio_chance/common/exceptions/reservation_exceptions.dart';
import 'package:studio_chance/common/enums/weekday.dart';
import 'package:studio_chance/domain/entities/day_group.dart';
import 'package:studio_chance/domain/entities/headcount_rule.dart';
import 'package:studio_chance/domain/entities/holiday_calendar.dart';
import 'package:studio_chance/domain/entities/price_setting.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/entities/time_slot.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/domain/use_cases/reservation_use_case.dart';

import '../../helpers/fake_entities.dart';
import '../../helpers/either_expectations.dart';
import '../../helpers/mocks.dart';

/// 평일(월~금) 시간당 요금 + 인원 추가 요금이 설정된 PriceSetting
///
/// - 기본 요금: 0~24시 시간당 [hourlyPrice]원
/// - 인원 추가: 기준 2명 초과 시 1인·1시간당 1,000원
PriceSetting _weekdayHourlySetting(int hourlyPrice) {
  return PriceSetting(
    dayGroups: [
      DayGroup(
        days: [
          Weekday.monday,
          Weekday.tuesday,
          Weekday.wednesday,
          Weekday.thursday,
          Weekday.friday,
        ],
        headcountRule: const HeadcountRule(
          headcountBase: 2,
          headcountExtraPrice: 1000,
          isHeadcountHourly: true,
          isHeadcountPerPerson: true,
        ),
        timeSlots: [
          TimeSlot(
            isAllDay: false,
            startTime: 0,
            endTime: 1440,
            price: hourlyPrice,
            isHourly: true,
            isPerPerson: false,
          ),
        ],
      ),
    ],
  );
}

/// 공간 A(시간당 10,000원), 공간 B(시간당 20,000원)를 가진 점포
final _pricedStore = fakeStore.copyWith(
  spaceOptions: [
    SpaceOption(
      id: 'space-a',
      name: '공간 A',
      priceSetting: _weekdayHourlySetting(10000),
    ),
    SpaceOption(
      id: 'space-b',
      name: '공간 B',
      priceSetting: _weekdayHourlySetting(20000),
    ),
  ],
);

/// 평일(월~금) 시간당 10,000원, 공휴일 시간당 50,000원인 요금표 (인원 추가 요금 없음)
PriceSetting _holidaySplitSetting() {
  DayGroup group(List<Weekday> days, int hourlyPrice) => DayGroup(
    days: days,
    headcountRule: const HeadcountRule(
      headcountBase: 999,
      headcountExtraPrice: 0,
      isHeadcountHourly: false,
      isHeadcountPerPerson: false,
    ),
    timeSlots: [
      TimeSlot(
        isAllDay: false,
        startTime: 0,
        endTime: 1440,
        price: hourlyPrice,
        isHourly: true,
        isPerPerson: false,
      ),
    ],
  );

  return PriceSetting(
    dayGroups: [
      group([
        Weekday.monday,
        Weekday.tuesday,
        Weekday.wednesday,
        Weekday.thursday,
        Weekday.friday,
      ], 10000),
      group([Weekday.holiday], 50000),
    ],
  );
}

final _holidayPricedStore = fakeStore.copyWith(
  spaceOptions: [
    SpaceOption(
      id: 'space-h',
      name: '공휴일 요금 공간',
      priceSetting: _holidaySplitSetting(),
    ),
  ],
);

void main() {
  late ReservationUseCaseImpl useCase;
  late MockReservationRepository mockReservationRepo;
  late MockUserRepository mockUserRepo;
  late MockStoreRepository mockStoreRepo;
  late MockHolidayRepository mockHolidayRepo;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    registerFallbackValue(FakeReservation());
    registerFallbackValue(ReservationStatus.pending);
  });

  setUp(() {
    mockReservationRepo = MockReservationRepository();
    mockUserRepo = MockUserRepository();
    mockStoreRepo = MockStoreRepository();
    // 기본값: store 없음 → 가격 계산 스킵, 기존 값 유지
    when(() => mockStoreRepo.getStore(any()))
        .thenAnswer((_) async => right(null));
    // 기본값: 시간이 겹치는 예약 없음
    when(() => mockStoreRepo.getSpaceOptions(any()))
        .thenAnswer((_) async => right(null));
    when(
      () => mockReservationRepo.getOverlappingReservations(
        storeId: any(named: 'storeId'),
        currentUid: any(named: 'currentUid'),
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    ).thenAnswer((_) async => right([]));
    mockHolidayRepo = MockHolidayRepository();
    // 기본값: 공휴일이 하나도 없는 공휴일 달력
    when(() => mockHolidayRepo.getHolidayCalendar(years: any(named: 'years')))
        .thenAnswer(
          (_) async => right(const HolidayCalendar(daysByYear: {2026: {}})),
        );
    useCase = ReservationUseCaseImpl(
      reservationRepository: mockReservationRepo,
      userRepository: mockUserRepo,
      storeRepository: mockStoreRepo,
      holidayRepository: mockHolidayRepo,
    );
  });

  // =========================================================================
  // createReservation
  // =========================================================================

  group('createReservation', () {
    test('작성자를 현재 로그인 유저와 예약 점포에서의 역할로 바꿔 Repository를 호출한다', () async {
      // 등록 창은 첫 점포에서의 역할(관리자)을 담아 보내고, 점포를 바꿔도 역할은 그대로다
      when(() => mockUserRepo.getCurrentUser()).thenAnswer(
        (_) async => right(
          fakeUser.copyWith(
            storeInfos: [
              fakeUser.storeInfos.first.copyWith(
                id: fakeReservation.storeSummary.id,
                role: UserRole.staff,
              ),
            ],
          ),
        ),
      );

      Reservation? capturedReservation;
      when(
        () => mockReservationRepo.createReservation(
          reservation: any(named: 'reservation'),
        ),
      ).thenAnswer((invocation) async {
        capturedReservation =
            invocation.namedArguments[#reservation] as Reservation;
        return right(capturedReservation!);
      });

      final result = await useCase.createReservation(
        reservation: fakeReservation,
      );

      expectRight(result);
      expect(capturedReservation?.writer.user.id, fakeUser.id);
      expect(capturedReservation?.writer.role, UserRole.staff);
    });

    test('예약 점포의 멤버가 아니면 저장하지 않고 권한 오류로 알린다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(fakeUser.copyWith(storeInfos: [])));

      final result = await useCase.createReservation(
        reservation: fakeReservation,
      );

      expect(expectLeft(result), isA<ReservationPermissionDeniedException>());
      verifyNever(
        () => mockReservationRepo.createReservation(
          reservation: any(named: 'reservation'),
        ),
      );
    });

    test('유저 조회 실패 시 left를 반환하고 Repository를 호출하지 않는다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => left(Exception('유저 없음')));

      final result = await useCase.createReservation(
        reservation: fakeReservation,
      );

      expectLeft(result);
      verifyNever(
        () => mockReservationRepo.createReservation(
          reservation: any(named: 'reservation'),
        ),
      );
    });

    test('현재 유저가 null이면 left를 반환한다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(null));

      final result = await useCase.createReservation(
        reservation: fakeReservation,
      );

      expectLeft(result);
    });

    test('Repository 실패 시 left를 전파한다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(fakeUser));
      when(
        () => mockReservationRepo.createReservation(
          reservation: any(named: 'reservation'),
        ),
      ).thenAnswer((_) async => left(Exception('생성 실패')));

      final result = await useCase.createReservation(
        reservation: fakeReservation,
      );

      expectLeft(result);
    });

    test('Store 조회 실패 시 left를 반환하고 Repository를 호출하지 않는다', () async {
      when(() => mockStoreRepo.getStore(any()))
          .thenAnswer((_) async => left(Exception('Store 조회 실패')));

      final result = await useCase.createReservation(
        reservation: fakeReservation,
      );

      expectLeft(result);
      verifyNever(() => mockUserRepo.getCurrentUser());
      verifyNever(
        () => mockReservationRepo.createReservation(
          reservation: any(named: 'reservation'),
        ),
      );
    });
  });

  // =========================================================================
  // getReservationsByDateRange
  // =========================================================================

  group('getReservationsByDateRange', () {
    final start = DateTime(2026, 5, 1);
    final end = DateTime(2026, 5, 31);

    test('currentUid를 자동으로 획득하여 Repository를 호출한다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(fakeUser));
      when(
        () => mockReservationRepo.getReservationsByDateRange(
          storeId: any(named: 'storeId'),
          currentUid: any(named: 'currentUid'),
          start: any(named: 'start'),
          end: any(named: 'end'),
        ),
      ).thenAnswer((_) async => right([fakeReservation]));

      final result = await useCase.getReservationsByDateRange(
        storeId: 'store-123',
        start: start,
        end: end,
      );

      expectRight(result);
      verify(
        () => mockReservationRepo.getReservationsByDateRange(
          storeId: 'store-123',
          currentUid: fakeUser.id,
          start: start,
          end: end,
        ),
      ).called(1);
    });

    test('유저 조회 실패 시 left를 반환한다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => left(Exception('유저 없음')));

      final result = await useCase.getReservationsByDateRange(
        storeId: 'store-123',
        start: start,
        end: end,
      );

      expectLeft(result);
    });

    test('Repository 실패 시 left를 전파한다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(fakeUser));
      when(
        () => mockReservationRepo.getReservationsByDateRange(
          storeId: any(named: 'storeId'),
          currentUid: any(named: 'currentUid'),
          start: any(named: 'start'),
          end: any(named: 'end'),
        ),
      ).thenAnswer((_) async => left(Exception('조회 실패')));

      final result = await useCase.getReservationsByDateRange(
        storeId: 'store-123',
        start: start,
        end: end,
      );

      expectLeft(result);
    });
  });

  // =========================================================================
  // updateReservation
  // =========================================================================

  group('updateReservation', () {
    // 예약 창을 열 때의 예약
    final opened = fakeReservation.copyWith(memo: '고치기 전 메모');

    setUp(() {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(fakeUser));
      // 기본값: 저장된 예약 없음 → 요금표 스냅샷이 없어 현재 요금 경로
      when(
        () => mockReservationRepo.getReservation(
          storeId: any(named: 'storeId'),
          reservationId: any(named: 'reservationId'),
          currentUid: any(named: 'currentUid'),
        ),
      ).thenAnswer((_) async => right(null));
    });

    test('창을 열 때의 예약과 고친 예약을 Repository에 넘긴다', () async {
      when(
        () => mockReservationRepo.updateReservation(
          original: any(named: 'original'),
          reservation: any(named: 'reservation'),
        ),
      ).thenAnswer((_) async => right(null));

      final result = await useCase.updateReservation(
        original: opened,
        reservation: fakeReservation,
      );

      expectRight(result);
      verify(
        () => mockReservationRepo.updateReservation(
          original: opened,
          reservation: fakeReservation,
        ),
      ).called(1);
    });

    test('Store 조회 실패 시 left를 반환하고 Repository를 호출하지 않는다', () async {
      when(() => mockStoreRepo.getStore(any()))
          .thenAnswer((_) async => left(Exception('Store 조회 실패')));

      final result = await useCase.updateReservation(
        original: opened,
        reservation: fakeReservation,
      );

      expectLeft(result);
      verifyNever(
        () => mockReservationRepo.updateReservation(
          original: any(named: 'original'),
          reservation: any(named: 'reservation'),
        ),
      );
    });

    test('저장된 예약 조회 실패 시 left를 반환하고 Repository를 호출하지 않는다', () async {
      when(
        () => mockReservationRepo.getReservation(
          storeId: any(named: 'storeId'),
          reservationId: any(named: 'reservationId'),
          currentUid: any(named: 'currentUid'),
        ),
      ).thenAnswer((_) async => left(Exception('예약 조회 실패')));

      final result = await useCase.updateReservation(
        original: opened,
        reservation: fakeReservation,
      );

      expectLeft(result);
      verifyNever(
        () => mockReservationRepo.updateReservation(
          original: any(named: 'original'),
          reservation: any(named: 'reservation'),
        ),
      );
    });
  });

  // =========================================================================
  // 가격 계산 (요금표 스냅샷)
  // =========================================================================

  // fakeReservation: 2026-05-01(금) 10:00~12:00, 4명, priceAdjustment -5,000원
  group('가격 계산', () {
    Reservation? capturedCreate;
    Reservation? capturedUpdate;

    setUp(() {
      capturedCreate = null;
      capturedUpdate = null;
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(fakeUser));
      when(
        () => mockReservationRepo.createReservation(
          reservation: any(named: 'reservation'),
        ),
      ).thenAnswer((invocation) async {
        capturedCreate = invocation.namedArguments[#reservation] as Reservation;
        return right(capturedCreate!);
      });
      when(
        () => mockReservationRepo.updateReservation(
          original: any(named: 'original'),
          reservation: any(named: 'reservation'),
        ),
      ).thenAnswer((invocation) async {
        capturedUpdate = invocation.namedArguments[#reservation] as Reservation;
        return right(null);
      });
      // 기본값: 저장된 예약 없음 → 수정 시에도 현재 요금 적용
      when(
        () => mockReservationRepo.getReservation(
          storeId: any(named: 'storeId'),
          reservationId: any(named: 'reservationId'),
          currentUid: any(named: 'currentUid'),
        ),
      ).thenAnswer((_) async => right(null));
    });

    void stubStoredReservation(Reservation stored) {
      when(
        () => mockReservationRepo.getReservation(
          storeId: stored.storeSummary.id,
          reservationId: stored.id,
          currentUid: fakeUser.id,
        ),
      ).thenAnswer((_) async => right(stored));
    }

    test(
      'createReservation: 점포 요금 설정으로 calculatedPrice/totalPrice를 계산해 저장한다',
      () async {
        when(() => mockStoreRepo.getStore(any()))
            .thenAnswer((_) async => right(_pricedStore));

        final result = await useCase.createReservation(
          reservation: fakeReservation.copyWith(spaceOptionId: 'space-a'),
        );

        expectRight(result);
        verify(() => mockStoreRepo.getStore(fakeStoreSummary.id)).called(1);
        // 기본 10,000 × 2시간 + 추가 인원 2명 × 1,000 × 2시간 = 24,000
        expect(capturedCreate?.calculatedPrice, 24000);
        // 24,000 + (-5,000)
        expect(capturedCreate?.totalPrice, 19000);
        // 이후 수정 시 재계산 기준이 되도록 사용한 요금표를 함께 저장한다
        expect(capturedCreate?.priceSetting, _weekdayHourlySetting(10000));
      },
    );

    test('createReservation: spaceOptionId에 해당하는 공간의 요금 설정을 사용한다', () async {
      when(() => mockStoreRepo.getStore(any()))
          .thenAnswer((_) async => right(_pricedStore));

      await useCase.createReservation(
        reservation: fakeReservation.copyWith(spaceOptionId: 'space-b'),
      );

      // 기본 20,000 × 2시간 + 추가 인원 2명 × 1,000 × 2시간 = 44,000
      expect(capturedCreate?.calculatedPrice, 44000);
      expect(capturedCreate?.totalPrice, 39000);
    });

    test('createReservation: 점포에 공간(요금 설정)이 없으면 기존 가격을 유지한다', () async {
      when(() => mockStoreRepo.getStore(any()))
          .thenAnswer((_) async => right(fakeStore.copyWith(spaceOptions: [])));

      await useCase.createReservation(
        // 화면이 보낸 요금표는 저장하지 않는다
        reservation: fakeReservation.copyWith(
          priceSetting: _weekdayHourlySetting(1),
        ),
      );

      expect(capturedCreate?.calculatedPrice, 50000);
      expect(capturedCreate?.totalPrice, 45000);
      expect(capturedCreate?.priceSetting, isNull);
    });

    test('updateReservation: 저장된 요금표가 없으면 현재 요금으로 계산하고 요금표를 저장한다', () async {
      when(() => mockStoreRepo.getStore(any()))
          .thenAnswer((_) async => right(_pricedStore));

      final result = await useCase.updateReservation(
        original: fakeReservation,
        reservation: fakeReservation.copyWith(spaceOptionId: 'space-a'),
      );

      // 화면이 보여줄 금액이므로 저장한 예약을 그대로 돌려준다
      expect(expectRight(result), capturedUpdate);
      verify(() => mockStoreRepo.getStore(fakeStoreSummary.id)).called(1);
      expect(capturedUpdate?.calculatedPrice, 24000);
      expect(capturedUpdate?.totalPrice, 19000);
      expect(capturedUpdate?.priceSetting, _weekdayHourlySetting(10000));
    });

    test('updateReservation: 점포에 공간(요금 설정)이 없으면 기존 가격을 유지한다', () async {
      when(() => mockStoreRepo.getStore(any()))
          .thenAnswer((_) async => right(fakeStore.copyWith(spaceOptions: [])));

      await useCase.updateReservation(
        original: fakeReservation,
        reservation: fakeReservation,
      );

      expect(capturedUpdate?.calculatedPrice, 50000);
      expect(capturedUpdate?.totalPrice, 45000);
    });

    group('저장된 요금표가 있을 때', () {
      // 예약 당시 공간 A 요금은 시간당 30,000원이었고, 지금은 10,000원으로 내려간 상황
      final stored = fakeReservation.copyWith(
        spaceOptionId: 'space-a',
        priceSetting: _weekdayHourlySetting(30000),
      );

      setUp(() {
        stubStoredReservation(stored);
        when(() => mockStoreRepo.getStore(any()))
            .thenAnswer((_) async => right(_pricedStore));
      });

      test('updateReservation: 점포 요금이 바뀌어도 저장된 요금표로 재계산한다', () async {
        final result = await useCase.updateReservation(
          original: stored,
          // 화면이 보낸 요금표는 신뢰하지 않고 저장된 요금표를 쓴다
          reservation: stored.copyWith(
            headCount: 3,
            priceSetting: _weekdayHourlySetting(1),
          ),
        );

        expectRight(result);
        // 30,000 × 2시간 + 추가 인원 1명 × 1,000 × 2시간 = 62,000
        expect(capturedUpdate?.calculatedPrice, 62000);
        expect(capturedUpdate?.totalPrice, 57000);
        expect(capturedUpdate?.priceSetting, _weekdayHourlySetting(30000));
        verifyNever(() => mockStoreRepo.getStore(any()));
      });

      test(
        'updateReservation: applyCurrentPrice면 현재 요금표로 재계산하고 요금표를 교체한다',
        () async {
          await useCase.updateReservation(
            original: stored,
            reservation: stored,
            applyCurrentPrice: true,
          );

          expect(capturedUpdate?.calculatedPrice, 24000);
          expect(capturedUpdate?.totalPrice, 19000);
          expect(capturedUpdate?.priceSetting, _weekdayHourlySetting(10000));
        },
      );

      test(
        'updateReservation: 현재 요금표를 구할 수 없으면 화면이 보낸 요금표 대신 저장된 요금표를 남긴다',
        () async {
          when(() => mockStoreRepo.getStore(any())).thenAnswer(
            (_) async => right(fakeStore.copyWith(spaceOptions: [])),
          );

          await useCase.updateReservation(
            original: stored,
            reservation: stored.copyWith(
              priceSetting: _weekdayHourlySetting(1),
            ),
            applyCurrentPrice: true,
          );

          expect(capturedUpdate?.priceSetting, _weekdayHourlySetting(30000));
        },
      );

      test('updateReservation: 공간이 바뀌면 새 공간의 현재 요금표를 적용한다', () async {
        await useCase.updateReservation(
          original: stored,
          reservation: stored.copyWith(spaceOptionId: 'space-b'),
        );

        // 20,000 × 2시간 + 추가 인원 2명 × 1,000 × 2시간 = 44,000
        expect(capturedUpdate?.calculatedPrice, 44000);
        expect(capturedUpdate?.totalPrice, 39000);
        expect(capturedUpdate?.priceSetting, _weekdayHourlySetting(20000));
      });
    });
  });

  // =========================================================================
  // 공휴일 요금 (ADR-0003)
  // =========================================================================

  group('공휴일 요금', () {
    // 2026-05-01(금) 10~12시 예약 — 평일이면 20,000원, 공휴일이면 100,000원
    final reservation = fakeReservation.copyWith(spaceOptionId: 'space-h');
    const mayFirstHoliday = HolidayCalendar(
      daysByYear: {
        2026: {
          '2026-05-01': ['노동절'],
          '2026-05-08': ['임시공휴일'],
        },
      },
    );
    Reservation? captured;

    setUp(() {
      captured = null;
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(fakeUser));
      when(() => mockStoreRepo.getStore(any()))
          .thenAnswer((_) async => right(_holidayPricedStore));
      when(() => mockHolidayRepo.getHolidayCalendar(years: any(named: 'years')))
          .thenAnswer((_) async => right(mayFirstHoliday));
      when(
        () => mockReservationRepo.createReservation(
          reservation: any(named: 'reservation'),
        ),
      ).thenAnswer((invocation) async {
        captured = invocation.namedArguments[#reservation] as Reservation;
        return right(captured!);
      });
      when(
        () => mockReservationRepo.updateReservation(
          original: any(named: 'original'),
          reservation: any(named: 'reservation'),
        ),
      ).thenAnswer((invocation) async {
        captured = invocation.namedArguments[#reservation] as Reservation;
        return right(null);
      });
    });

    void stubStored(Reservation stored) {
      when(
        () => mockReservationRepo.getReservation(
          storeId: stored.storeSummary.id,
          reservationId: stored.id,
          currentUid: fakeUser.id,
        ),
      ).thenAnswer((_) async => right(stored));
    }

    test('createReservation: 현재 공휴일 달력으로 계산하고 공휴일 스냅샷을 저장한다', () async {
      await useCase.createReservation(reservation: reservation);

      expect(captured?.calculatedPrice, 100000);
      expect(captured?.holidayDates, ['2026-05-01']);
    });

    test('createReservation: 공휴일 달력을 읽지 못하면 평일로 계산한다', () async {
      when(() => mockHolidayRepo.getHolidayCalendar(years: any(named: 'years')))
          .thenAnswer((_) async => left(Exception('네트워크 오류')));

      final result = await useCase.createReservation(reservation: reservation);

      expectRight(result);
      expect(captured?.calculatedPrice, 20000);
      expect(captured?.holidayDates, isEmpty);
    });

    group('저장된 공휴일 스냅샷이 있을 때', () {
      // 예약 당시에는 5/1이 공휴일이 아니었다
      final stored = reservation.copyWith(
        priceSetting: _holidaySplitSetting(),
        holidayDates: [],
      );

      setUp(() => stubStored(stored));

      test('updateReservation: 공휴일 달력이 바뀌어도 저장된 공휴일 판정으로 재계산한다', () async {
        await useCase.updateReservation(
          original: stored,
          // 화면이 보낸 스냅샷은 신뢰하지 않는다
          reservation: stored.copyWith(
            memo: '메모 변경',
            holidayDates: ['2026-05-01'],
          ),
        );

        expect(captured?.calculatedPrice, 20000);
        expect(captured?.holidayDates, isEmpty);
      });

      test(
        'updateReservation: applyCurrentPrice면 현재 공휴일 달력으로 재계산하고 스냅샷을 교체한다',
        () async {
          await useCase.updateReservation(
            original: stored,
            reservation: stored,
            applyCurrentPrice: true,
          );

          expect(captured?.calculatedPrice, 100000);
          expect(captured?.holidayDates, ['2026-05-01']);
        },
      );

      test('updateReservation: 저장된 기간 밖으로 옮긴 날짜는 현재 공휴일 달력으로 판정한다', () async {
        await useCase.updateReservation(
          original: stored,
          reservation: stored.copyWith(
            startTime: DateTime(2026, 5, 8, 10),
            endTime: DateTime(2026, 5, 8, 12),
          ),
        );

        expect(captured?.calculatedPrice, 100000);
        expect(captured?.holidayDates, ['2026-05-08']);
      });
    });
  });

  // =========================================================================
  // 점포 이동 (original과 점포가 다른 updateReservation)
  // =========================================================================

  group('점포 이동', () {
    final storeB = fakeStoreSummary.copyWith(id: 'store-b', name: '점포 B');
    // 예약 당시 요금표(시간당 30,000원)를 가진 원래 점포의 예약
    final stored = fakeReservation.copyWith(
      spaceOptionId: 'space-a',
      priceSetting: _weekdayHourlySetting(30000),
    );
    // 원래 점포는 ADMIN, 옮길 점포는 STAFF인 사용자
    final mover = fakeUserWithStores([fakeStoreSummary.id, storeB.id])
        .copyWith(id: 'user-mover');
    final moverInStoreB = mover.copyWith(
      storeInfos: [
        mover.storeInfos.first,
        mover.storeInfos.last.copyWith(role: UserRole.staff),
      ],
    );

    Reservation? capturedMove;

    setUp(() {
      capturedMove = null;
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(moverInStoreB));
      when(
        () => mockReservationRepo.getReservation(
          storeId: fakeStoreSummary.id,
          reservationId: stored.id,
          currentUid: moverInStoreB.id,
        ),
      ).thenAnswer((_) async => right(stored));
      when(() => mockStoreRepo.getStore(any()))
          .thenAnswer((_) async => right(_pricedStore));
      when(
        () => mockReservationRepo.moveReservation(
          reservation: any(named: 'reservation'),
          original: any(named: 'original'),
        ),
      ).thenAnswer((invocation) async {
        capturedMove = invocation.namedArguments[#reservation] as Reservation;
        return right(null);
      });
    });

    test('원래 점포에서 이동하고, 작성자를 옮긴 사람과 새 점포 역할로 바꾼다', () async {
      final result = await useCase.updateReservation(
        original: stored,
        reservation: stored.copyWith(storeSummary: storeB),
      );

      expect(expectRight(result), capturedMove);
      verify(
        () => mockReservationRepo.moveReservation(
          original: stored,
          reservation: any(named: 'reservation'),
        ),
      ).called(1);
      verifyNever(
        () => mockReservationRepo.updateReservation(
          original: any(named: 'original'),
          reservation: any(named: 'reservation'),
        ),
      );
      expect(capturedMove?.storeSummary.id, storeB.id);
      expect(capturedMove?.writer.user.id, 'user-mover');
      expect(capturedMove?.writer.role, UserRole.staff);
    });

    test('새 점포의 현재 요금표로 계산한다', () async {
      await useCase.updateReservation(
        original: stored,
        reservation: stored.copyWith(storeSummary: storeB),
      );

      verify(() => mockStoreRepo.getStore(storeB.id)).called(1);
      expect(capturedMove?.calculatedPrice, 24000);
      expect(capturedMove?.priceSetting, _weekdayHourlySetting(10000));
    });

    test('공휴일 스냅샷도 현재 공휴일 달력으로 다시 만든다', () async {
      // 원래 점포에서는 5/1을 공휴일로 계산해 저장했지만, 현재 공휴일 달력에는 공휴일이 없다
      final storedWithHoliday = stored.copyWith(holidayDates: ['2026-05-01']);
      when(
        () => mockReservationRepo.getReservation(
          storeId: fakeStoreSummary.id,
          reservationId: stored.id,
          currentUid: moverInStoreB.id,
        ),
      ).thenAnswer((_) async => right(storedWithHoliday));

      await useCase.updateReservation(
        original: storedWithHoliday,
        reservation: storedWithHoliday.copyWith(storeSummary: storeB),
      );

      expect(capturedMove?.holidayDates, isEmpty);
    });

    test('새 점포의 멤버가 아니면 left를 반환하고 이동하지 않는다', () async {
      when(() => mockUserRepo.getCurrentUser()).thenAnswer(
        (_) async => right(fakeUserWithStores([fakeStoreSummary.id])),
      );

      final result = await useCase.updateReservation(
        original: stored,
        reservation: stored.copyWith(storeSummary: storeB),
      );

      expect(expectLeft(result), isA<ReservationPermissionDeniedException>());
      verifyNever(
        () => mockReservationRepo.moveReservation(
          reservation: any(named: 'reservation'),
          original: any(named: 'original'),
        ),
      );
    });

    test('점포가 같으면 이동하지 않고 수정한다', () async {
      when(
        () => mockReservationRepo.updateReservation(
          original: any(named: 'original'),
          reservation: any(named: 'reservation'),
        ),
      ).thenAnswer((_) async => right(null));

      await useCase.updateReservation(original: stored, reservation: stored);

      verify(
        () => mockReservationRepo.updateReservation(
          original: any(named: 'original'),
          reservation: any(named: 'reservation'),
        ),
      ).called(1);
      verifyNever(
        () => mockReservationRepo.moveReservation(
          reservation: any(named: 'reservation'),
          original: any(named: 'original'),
        ),
      );
    });
  });

  // =========================================================================
  // 시간이 겹치는 예약
  // =========================================================================

  group('시간이 겹치는 예약', () {
    final storeB = fakeStoreSummary.copyWith(id: 'store-b', name: '점포 B');
    final saved = fakeReservation.copyWith(spaceOptionId: 'space-a');
    Reservation booked(String id, String name) =>
        saved.copyWith(id: id, customerName: name);

    /// 저장된 예약의 메모·시간·공간 등
    late List<Reservation> written;

    void stubOverlaps(Either<Exception, List<Reservation>> result) => when(
      () => mockReservationRepo.getOverlappingReservations(
        storeId: any(named: 'storeId'),
        currentUid: any(named: 'currentUid'),
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    ).thenAnswer((_) async => result);

    void verifyNoOverlapQuery() => verifyNever(
      () => mockReservationRepo.getOverlappingReservations(
        storeId: any(named: 'storeId'),
        currentUid: any(named: 'currentUid'),
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    );

    setUp(() {
      written = [];
      Future<Either<Exception, T>> write<T>(Invocation invocation, T value) {
        written.add(invocation.namedArguments[#reservation] as Reservation);
        return Future.value(right(value));
      }

      when(() => mockUserRepo.getCurrentUser()).thenAnswer(
        (_) async =>
            right(fakeUserWithStores([fakeStoreSummary.id, storeB.id])),
      );
      when(() => mockStoreRepo.getSpaceOptions(any()))
          .thenAnswer((_) async => right(_pricedStore.spaceOptions));
      when(
        () => mockReservationRepo.getReservation(
          storeId: any(named: 'storeId'),
          reservationId: any(named: 'reservationId'),
          currentUid: any(named: 'currentUid'),
        ),
      ).thenAnswer((_) async => right(saved));
      when(
        () => mockReservationRepo.createReservation(
          reservation: any(named: 'reservation'),
        ),
      ).thenAnswer((invocation) => write(invocation, saved));
      when(
        () => mockReservationRepo.updateReservation(
          original: any(named: 'original'),
          reservation: any(named: 'reservation'),
        ),
      ).thenAnswer((invocation) => write<void>(invocation, null));
      when(
        () => mockReservationRepo.moveReservation(
          original: any(named: 'original'),
          reservation: any(named: 'reservation'),
        ),
      ).thenAnswer((invocation) => write<void>(invocation, null));
    });

    test('등록: 있으면 저장하지 않고 한 명의 이름과 건수를 알린다', () async {
      stubOverlaps(
        right([booked('a', '김예약'), booked('b', '이예약'), booked('c', '박예약')]),
      );

      final result = await useCase.createReservation(reservation: saved);

      final error = expectLeft(result);
      expect(
        error,
        isA<ReservationOverlapException>()
            .having((e) => e.customerName, 'customerName', '김예약')
            .having((e) => e.overlapCount, 'overlapCount', 3)
            .having((e) => e.content, 'content', contains('김예약 님 외 2건')),
      );
      expect(written, isEmpty);
    });

    test('등록: 예약 점포에서 예약 시간으로 조회한다', () async {
      expectRight(await useCase.createReservation(reservation: saved));

      verify(
        () => mockReservationRepo.getOverlappingReservations(
          storeId: saved.storeSummary.id,
          currentUid: fakeUser.id,
          start: saved.startTime,
          end: saved.endTime,
        ),
      ).called(1);
      expect(written, hasLength(1));
    });

    test('등록: 취소한 예약과 다른 공간의 예약뿐이면 저장한다', () async {
      stubOverlaps(
        right([
          booked('a', '김예약').copyWith(status: ReservationStatus.canceled),
          booked('b', '이예약').copyWith(spaceOptionId: 'space-b'),
        ]),
      );

      expectRight(await useCase.createReservation(reservation: saved));
      expect(written, hasLength(1));
    });

    // 저장됐는데 응답만 받지 못해 다시 저장하면 방금 저장한 자신이 조회된다
    test('등록: 자기 자신만 조회되면 저장한다', () async {
      stubOverlaps(right([saved]));

      expectRight(await useCase.createReservation(reservation: saved));
      expect(written, hasLength(1));
    });

    test('등록: 겹쳐도 저장하기로 했으면 확인하지 않고 저장한다', () async {
      stubOverlaps(right([booked('a', '김예약')]));

      expectRight(
        await useCase.createReservation(reservation: saved, allowOverlap: true),
      );
      expect(written, hasLength(1));
      verifyNoOverlapQuery();
    });

    test('등록: 취소 상태로 등록하면 확인하지 않는다', () async {
      expectRight(
        await useCase.createReservation(
          reservation: saved.copyWith(status: ReservationStatus.canceled),
        ),
      );
      expect(written, hasLength(1));
      verifyNoOverlapQuery();
    });

    test('등록·수정: 조회하지 못하면 저장하지 않고 그 이유를 알린다', () async {
      stubOverlaps(left(ReservationNetworkException(message: '오프라인')));

      final created = await useCase.createReservation(reservation: saved);
      final updated = await useCase.updateReservation(
        original: saved,
        reservation: saved.copyWith(startTime: DateTime(2026, 5, 1, 9)),
      );

      expect(expectLeft(created), isA<ReservationNetworkException>());
      expect(expectLeft(updated), isA<ReservationNetworkException>());
      expect(written, isEmpty);
    });

    // 공간을 모르면 다른 공간의 예약을 겹친다고 하거나 겹치는 예약을 놓친다
    test('등록: 공간 목록을 받지 못하면 저장하지 않고 그 이유를 알린다', () async {
      when(() => mockStoreRepo.getSpaceOptions(any()))
          .thenAnswer((_) async => left(Exception('점포 조회 실패')));

      expectLeft(await useCase.createReservation(reservation: saved));
      expect(written, isEmpty);
    });

    test('수정: 이미 겹친 예약에서 관계없는 값만 고치면 확인하지 않고 저장한다', () async {
      stubOverlaps(right([booked('a', '김예약')]));

      expectRight(
        await useCase.updateReservation(
          original: saved,
          reservation: saved.copyWith(memo: '새 메모', customerName: '새 이름'),
        ),
      );
      expect(written, hasLength(1));
      verifyNoOverlapQuery();
    });

    final edits = <String, (Reservation, Reservation)>{
      '시간을 바꾸면': (saved, saved.copyWith(startTime: DateTime(2026, 5, 1, 9))),
      '공간을 바꾸면': (saved.copyWith(spaceOptionId: 'space-b'), saved),
      '취소한 예약을 되살리면': (
        saved.copyWith(status: ReservationStatus.canceled),
        saved,
      ),
    };
    for (final MapEntry(key: name, value: (original, edited))
        in edits.entries) {
      test('수정: $name 겹치는 예약을 알리고, 그래도 저장하기로 하면 저장한다', () async {
        stubOverlaps(right([booked('a', '김예약')]));

        final blocked = await useCase.updateReservation(
          original: original,
          reservation: edited,
        );
        expect(expectLeft(blocked), isA<ReservationOverlapException>());
        expect(written, isEmpty);

        expectRight(
          await useCase.updateReservation(
            original: original,
            reservation: edited,
            allowOverlap: true,
          ),
        );
        expect(written, hasLength(1));
      });
    }

    test('점포 이동: 옮길 점포의 예약과 비교한다', () async {
      final moved = saved.copyWith(storeSummary: storeB);
      stubOverlaps(right([booked('a', '김예약').copyWith(storeSummary: storeB)]));

      final result = await useCase.updateReservation(
        original: saved,
        reservation: moved,
      );

      expect(expectLeft(result), isA<ReservationOverlapException>());
      expect(written, isEmpty);
      verify(() => mockStoreRepo.getSpaceOptions(storeB.id)).called(1);
      verify(
        () => mockReservationRepo.getOverlappingReservations(
          storeId: storeB.id,
          currentUid: any(named: 'currentUid'),
          start: any(named: 'start'),
          end: any(named: 'end'),
        ),
      ).called(1);
    });
  });

  // =========================================================================
  // deleteReservation
  // =========================================================================

  group('deleteReservation', () {
    test('올바른 파라미터로 Repository를 호출한다', () async {
      when(
        () => mockReservationRepo.deleteReservation(
          storeId: any(named: 'storeId'),
          reservationId: any(named: 'reservationId'),
        ),
      ).thenAnswer((_) async => right(null));

      final result = await useCase.deleteReservation(
        storeId: 'store-123',
        reservationId: 'res-001',
      );

      expectRight(result);
      verify(
        () => mockReservationRepo.deleteReservation(
          storeId: 'store-123',
          reservationId: 'res-001',
        ),
      ).called(1);
    });
  });

  // =========================================================================
  // updateReservationStatus
  // =========================================================================

  group('updateReservationStatus', () {
    test('올바른 파라미터로 Repository를 호출한다', () async {
      when(
        () => mockReservationRepo.updateReservationStatus(
          storeId: any(named: 'storeId'),
          reservationId: any(named: 'reservationId'),
          status: any(named: 'status'),
        ),
      ).thenAnswer((_) async => right(null));

      final result = await useCase.updateReservationStatus(
        storeId: 'store-123',
        reservationId: 'res-001',
        status: ReservationStatus.canceled,
      );

      expectRight(result);
      verify(
        () => mockReservationRepo.updateReservationStatus(
          storeId: 'store-123',
          reservationId: 'res-001',
          status: ReservationStatus.canceled,
        ),
      ).called(1);
    });
  });

  // =========================================================================
  // watchReservationsByDateRange
  // =========================================================================

  group('watchReservationsByDateRange', () {
    final start = DateTime(2026, 5, 1);
    final end = DateTime(2026, 5, 31);

    test('유저 조회 실패 시 스트림이 에러를 방출한다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => left(Exception('유저 없음')));

      final stream = useCase.watchReservationsByDateRange(
        storeId: 'store-123',
        start: start,
        end: end,
      );

      await expectLater(stream, emitsError(isA<Exception>()));
    });

    test('유저가 null이면 스트림이 AuthUserNotFoundException을 방출한다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(null));

      final stream = useCase.watchReservationsByDateRange(
        storeId: 'store-123',
        start: start,
        end: end,
      );

      await expectLater(stream, emitsError(isA<AuthUserNotFoundException>()));
    });

    test('유저 조회 성공 시 Repository 스트림을 그대로 전달한다', () async {
      when(() => mockUserRepo.getCurrentUser())
          .thenAnswer((_) async => right(fakeUser));
      when(
        () => mockReservationRepo.watchReservationsByDateRange(
          storeId: any(named: 'storeId'),
          currentUid: any(named: 'currentUid'),
          start: any(named: 'start'),
          end: any(named: 'end'),
        ),
      ).thenAnswer((_) => Stream.value([fakeReservation]));

      final stream = useCase.watchReservationsByDateRange(
        storeId: 'store-123',
        start: start,
        end: end,
      );

      await expectLater(stream, emits([fakeReservation]));
    });
  });
}
