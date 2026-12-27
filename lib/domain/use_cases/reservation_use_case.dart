import 'package:fpdart/fpdart.dart';
import 'package:logger/logger.dart';
import 'package:studio_chance/domain/entities/holiday_calendar.dart';
import 'package:studio_chance/domain/entities/price_setting.dart';
import 'package:studio_chance/common/exceptions/reservation_exceptions.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/entities/store_member_info.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/domain/use_cases/use_case_helpers.dart';
import 'package:studio_chance/domain/repository_interfaces/holiday_repository.dart';
import 'package:studio_chance/domain/repository_interfaces/reservation_repository.dart';
import 'package:studio_chance/domain/repository_interfaces/store_repository.dart';
import 'package:studio_chance/domain/repository_interfaces/user_repository.dart';

abstract interface class ReservationUseCase {
  /// 예약 생성
  ///
  /// writerId는 현재 로그인된 사용자로 자동 설정됩니다.
  ///
  /// 같은 점포·공간에 시간이 겹치는 예약이 있으면 저장하지 않고 [ReservationOverlapException]을
  /// 반환한다. 겹치는지 조회하지 못해도 저장하지 않는다. [allowOverlap]이 true면(사용자가 그래도
  /// 저장하기로 함) 확인하지 않고 저장한다.
  Future<Either<Exception, Reservation>> createReservation({
    required Reservation reservation,
    bool allowOverlap = false,
  });

  /// 예약 단일 조회
  Future<Either<Exception, Reservation?>> getReservation({
    required String storeId,
    required String reservationId,
  });

  /// 날짜 범위로 예약 목록 조회
  ///
  /// [start] 이상 [end] 미만의 startTime을 가진 예약을 반환합니다.
  Future<Either<Exception, List<Reservation>>> getReservationsByDateRange({
    required String storeId,
    required DateTime start,
    required DateTime end,
  });

  /// 날짜 범위 예약 실시간 구독
  ///
  /// 내부적으로 최초 구독 시점에 현재 로그인 유저를 1회 조회하여 이후
  /// Repository 스트림에 고정 전달한다. 조회 시점에 로그인 상태가 아직
  /// 확정되지 않았다면([AuthUserNotFoundException]) 스트림은 에러를 1회
  /// 방출한 뒤 영구 종료된다 — 자동 재구독은 하지 않는다.
  ///
  /// 따라서 호출부는 인증 상태가 확정된 이후에만 구독을 시작해야 한다.
  /// (`home_reservations_provider.dart`의 `homeReservations`는
  /// `currentUserProvider.future`를 먼저 await한 뒤 구독을 시작하여
  /// 이 경쟁 조건을 회피한다.)
  ///
  /// 에러는 스트림 에러로 전파된다.
  Stream<List<Reservation>> watchReservationsByDateRange({
    required String storeId,
    required DateTime start,
    required DateTime end,
  });

  /// 예약 정보 수정
  ///
  /// 가격은 저장된 예약의 요금표 스냅샷([Reservation.priceSetting])과 공휴일 스냅샷
  /// ([Reservation.holidayDates])으로 재계산하므로, 점포 요금이나 공휴일 달력이 바뀌어도
  /// 예약 가격이 저절로 바뀌지 않는다. 다음 경우에만 점포의 현재 요금표와 현재 공휴일
  /// 달력으로 재계산하고 두 스냅샷을 교체한다.
  /// - [applyCurrentPrice]가 true (사용자가 현재 요금 적용을 선택)
  /// - 점포나 공간이 바뀜 (원래 스냅샷은 다른 공간의 요금표)
  /// - 저장된 스냅샷이 없음
  ///
  /// 요금표를 유지하더라도 저장된 예약 기간 밖으로 옮긴 날짜는 현재 공휴일 달력으로 판정한다.
  ///
  /// [original]은 예약 창을 열 때의 예약이다. 그 뒤 다른 멤버가 예약을 고쳤으면 저장하지 않고
  /// [ReservationUpdateConflictException]을 반환한다.
  ///
  /// [original]과 [reservation]의 점포가 다르면 예약을 새 점포로 이동한다.
  /// 이때 작성자는 현재 사용자와 새 점포에서의 역할로 바뀌며, 새 점포의 멤버가 아니면
  /// [ReservationPermissionDeniedException]을 반환한다.
  ///
  /// 시간·점포·공간을 바꾸거나 취소한 예약을 되살리면 [createReservation]처럼 겹치는 예약을
  /// 확인한다. 이동할 때는 새 점포의 예약과 비교한다.
  ///
  /// 가격과 작성자를 여기서 정하므로 실제로 저장한 예약을 돌려준다. 화면은 자기가 보낸 값이
  /// 아니라 이 예약을 보여준다.
  Future<Either<Exception, Reservation>> updateReservation({
    required Reservation original,
    required Reservation reservation,
    bool applyCurrentPrice = false,
    bool allowOverlap = false,
  });

  /// 예약 삭제
  Future<Either<Exception, void>> deleteReservation({
    required String storeId,
    required String reservationId,
  });

  /// 예약 상태 변경
  Future<Either<Exception, void>> updateReservationStatus({
    required String storeId,
    required String reservationId,
    required ReservationStatus status,
  });

  /// 동일 고객(예약자명 + 연락처)의 해당 점포 예약 수 조회
  Future<Either<Exception, int>> getReservationCountByCustomer({
    required String storeId,
    required String customerName,
    required String customerPhone,
  });
}

/// 가격 계산에 점포의 현재 요금표가 필요해 [StoreRepository]도 주입받는다 (D3)
class ReservationUseCaseImpl implements ReservationUseCase {
  final ReservationRepository _reservationRepository;
  final UserRepository _userRepository;
  final StoreRepository _storeRepository;
  final HolidayRepository _holidayRepository;
  final Logger _logger = Logger();

  ReservationUseCaseImpl({
    required this._reservationRepository,
    required this._userRepository,
    required this._storeRepository,
    required this._holidayRepository,
  });

  @override
  Future<Either<Exception, Reservation>> createReservation({
    required Reservation reservation,
    bool allowOverlap = false,
  }) async {
    // 새 예약에는 저장된 스냅샷이 없다 — 화면이 보낸 스냅샷은 쓰지 않는다
    final unpriced = reservation.copyWith(
      priceSetting: null,
      holidayDates: null,
    );
    final calendar = await _holidayCalendarFor(unpriced);
    final pricedResult = await _applyCurrentPrice(unpriced, calendar);

    return pricedResult.fold(
      (error) => Future.value(left(error)),
      (priced) => getCurrentUserOrThrow(_userRepository).flatMap((currentUser) {
        // 등록 창에서 점포를 바꿨을 수 있으므로 역할은 예약 점포에서 다시 구한다
        final role = currentUser.roleIn(priced.storeSummary.id);
        if (role == null) {
          return TaskEither<Exception, Reservation>.left(
            ReservationPermissionDeniedException(
              message: '예약할 점포의 멤버가 아닙니다. storeId: ${priced.storeSummary.id}',
            ),
          );
        }

        final reservationWithWriter = priced.copyWith(
          writer: StoreMemberInfo(user: currentUser, role: role),
        );

        return _checkOverlap(
          reservationWithWriter,
          currentUid: currentUser.id,
          allowOverlap: allowOverlap,
        ).flatMap(
          (_) => TaskEither(
            () => _reservationRepository.createReservation(
              reservation: reservationWithWriter,
            ),
          ),
        );
      }).run(),
    );
  }

  @override
  Future<Either<Exception, Reservation?>> getReservation({
    required String storeId,
    required String reservationId,
  }) {
    return getCurrentUserOrThrow(_userRepository).flatMap((currentUser) {
      return TaskEither(
        () => _reservationRepository.getReservation(
          storeId: storeId,
          reservationId: reservationId,
          currentUid: currentUser.id,
        ),
      );
    }).run();
  }

  @override
  Future<Either<Exception, List<Reservation>>> getReservationsByDateRange({
    required String storeId,
    required DateTime start,
    required DateTime end,
  }) {
    return getCurrentUserOrThrow(_userRepository).flatMap((currentUser) {
      return TaskEither(
        () => _reservationRepository.getReservationsByDateRange(
          storeId: storeId,
          currentUid: currentUser.id,
          start: start,
          end: end,
        ),
      );
    }).run();
  }

  @override
  Stream<List<Reservation>> watchReservationsByDateRange({
    required String storeId,
    required DateTime start,
    required DateTime end,
  }) {
    return Stream.fromFuture(getCurrentUserOrThrow(_userRepository).run())
        .asyncExpand(
          (result) => result.fold(
            (error) => Stream.error(error),
            (user) => _reservationRepository.watchReservationsByDateRange(
              storeId: storeId,
              currentUid: user.id,
              start: start,
              end: end,
            ),
          ),
        );
  }

  @override
  Future<Either<Exception, Reservation>> updateReservation({
    required Reservation original,
    required Reservation reservation,
    bool applyCurrentPrice = false,
    bool allowOverlap = false,
  }) {
    final storedStoreId = original.storeSummary.id;
    final isMoving = storedStoreId != reservation.storeSummary.id;

    return getCurrentUserOrThrow(_userRepository).flatMap((currentUser) {
      // 이동하면 작성자는 옮긴 사람과 새 점포에서의 역할로 바뀐다
      final roleInTarget = currentUser.roleIn(reservation.storeSummary.id);
      if (isMoving && roleInTarget == null) {
        return TaskEither<Exception, Reservation>.left(
          ReservationPermissionDeniedException(
            message:
                '이동할 점포의 멤버가 아닙니다. storeId: ${reservation.storeSummary.id}',
          ),
        );
      }

      return TaskEither(
            () => _reservationRepository.getReservation(
              storeId: storedStoreId,
              reservationId: reservation.id,
              currentUid: currentUser.id,
            ),
          )
          .flatMap((stored) {
            // 화면이 보낸 스냅샷은 신뢰하지 않고 저장된 예약의 스냅샷으로 바꿔 둔다 —
            // 현재 요금표를 구하지 못해 그대로 저장되는 경로에서도 지켜지도록
            final base = reservation.copyWith(
              priceSetting: stored?.priceSetting,
              holidayDates: stored?.holidayDates,
            );
            // 스냅샷을 유지하는 수정이면 그 기준이 되는 저장된 예약, 아니면 null
            final snapshotSource =
                !applyCurrentPrice &&
                    stored != null &&
                    stored.keepsPriceSettingFor(base)
                ? stored
                : null;
            return TaskEither<Exception, Reservation>(() async {
              final calendar = await _holidayCalendarFor(base);
              if (snapshotSource == null) {
                return _applyCurrentPrice(base, calendar);
              }
              return right(
                _applyPriceSetting(
                  base,
                  base.priceSetting!,
                  snapshotSource.holidayCheckerFor(base, calendar),
                ),
              );
            });
          })
          .flatMap(
            (priced) => _checkOverlap(
              priced,
              original: original,
              currentUid: currentUser.id,
              allowOverlap: allowOverlap,
            ).map((_) => priced),
          )
          .map(
            (priced) => isMoving
                ? priced.copyWith(
                    writer: StoreMemberInfo(
                      user: currentUser,
                      role: roleInTarget!,
                    ),
                  )
                : priced,
          )
          .flatMap(
            (saving) => TaskEither(
              () => isMoving
                  ? _reservationRepository.moveReservation(
                      original: original,
                      reservation: saving,
                    )
                  : _reservationRepository.updateReservation(
                      original: original,
                      reservation: saving,
                    ),
            ).map((_) => saving),
          );
    }).run();
  }

  @override
  Future<Either<Exception, void>> deleteReservation({
    required String storeId,
    required String reservationId,
  }) {
    return _reservationRepository.deleteReservation(
      storeId: storeId,
      reservationId: reservationId,
    );
  }

  @override
  Future<Either<Exception, void>> updateReservationStatus({
    required String storeId,
    required String reservationId,
    required ReservationStatus status,
  }) {
    return _reservationRepository.updateReservationStatus(
      storeId: storeId,
      reservationId: reservationId,
      status: status,
    );
  }

  @override
  Future<Either<Exception, int>> getReservationCountByCustomer({
    required String storeId,
    required String customerName,
    required String customerPhone,
  }) {
    return _reservationRepository.getReservationCountByCustomer(
      storeId: storeId,
      customerName: customerName,
      customerPhone: customerPhone,
    );
  }

  // ===========================================================================
  // Private Helpers
  // ===========================================================================

  /// 같은 점포·공간에 [reservation]과 시간이 겹치는 예약이 있으면 [ReservationOverlapException]으로
  /// 실패한다. [original]은 수정할 때만 넘기며, 확인할 필요가 없는 수정이면 통과한다.
  ///
  /// 두 사람이 동시에 저장하면 서로의 예약이 아직 보이지 않아 둘 다 통과할 수 있다. 앱의 Firestore
  /// 트랜잭션은 쿼리를 할 수 없어 확인과 저장을 하나로 묶지 못한다.
  TaskEither<Exception, Unit> _checkOverlap(
    Reservation reservation, {
    required String currentUid,
    required bool allowOverlap,
    Reservation? original,
  }) {
    if (allowOverlap || reservation.status == ReservationStatus.canceled) {
      return TaskEither.right(unit);
    }

    final storeId = reservation.storeSummary.id;
    return TaskEither(() => _storeRepository.getSpaceOptions(storeId))
        .flatMap((spaces) {
          final spaceOptions = spaces ?? const <SpaceOption>[];
          if (original != null &&
              !reservation.needsOverlapCheckFrom(original, spaceOptions)) {
            return TaskEither.right(unit);
          }

          return TaskEither(
            () => _reservationRepository.getOverlappingReservations(
              storeId: storeId,
              currentUid: currentUid,
              start: reservation.startTime,
              end: reservation.endTime,
            ),
          ).flatMap((candidates) {
            final overlaps = candidates
                .where((other) => reservation.overlapsWith(other, spaceOptions))
                .toList();
            return overlaps.isEmpty
                ? TaskEither.right(unit)
                : TaskEither.left(
                    ReservationOverlapException(
                      customerName: overlaps.first.customerName,
                      overlapCount: overlaps.length,
                    ),
                  );
          });
        });
  }

  /// [reservation]의 가격 계산에 필요한 연도의 공휴일 달력.
  ///
  /// 읽지 못하면 빈 달력(모든 연도를 모름)을 돌려줘 공휴일이 아닌 것으로 계산되게 한다 —
  /// 공휴일 판정 실패로 예약 저장을 막지 않는다.
  Future<HolidayCalendar> _holidayCalendarFor(Reservation reservation) async {
    final years = reservation.pricedYears;
    final result = await _holidayRepository.getHolidayCalendar(years: years);
    return result.fold((error) {
      _logger.w('공휴일 달력 조회 실패 — 공휴일이 아닌 것으로 계산한다. years: $years', error: error);
      return const HolidayCalendar();
    }, (calendar) => calendar);
  }

  /// Store의 현재 PriceSetting과 현재 공휴일 달력으로 가격을 계산하고, 두 스냅샷을 저장한 예약 반환.
  ///
  /// Store 조회 자체가 실패(네트워크 등)하면 에러를 그대로 전파한다.
  /// Store가 존재하지 않거나 공간(요금표)이 없으면 기존 값을 유지한다.
  Future<Either<Exception, Reservation>> _applyCurrentPrice(
    Reservation reservation,
    HolidayCalendar calendar,
  ) async {
    final storeResult = await _storeRepository.getStore(
      reservation.storeSummary.id,
    );

    return storeResult.fold(
      (error) {
        _logger.w(
          '가격 계산을 위한 Store 조회 실패 — storeId: ${reservation.storeSummary.id}',
          error: error,
        );
        return left(error);
      },
      (store) {
        if (store == null) {
          _logger.w('점포가 없어 예약에 저장된 가격을 유지한다');
          return right(reservation);
        }

        final priceSetting = store.priceSettingForSpace(
          reservation.spaceOptionId,
        );
        if (priceSetting == null) {
          _logger.w(
            '공간의 요금표가 없어 예약에 저장된 가격을 유지한다 — spaceOptionId: ${reservation.spaceOptionId}',
          );
          return right(reservation);
        }

        return right(
          _applyPriceSetting(
            reservation,
            priceSetting,
            calendar.isHolidayForPricing,
          ),
        );
      },
    );
  }

  /// [priceSetting]과 [isHoliday]로 calculatedPrice, totalPrice를 계산하고
  /// 요금표·공휴일 판정을 스냅샷으로 함께 담은 예약 반환.
  Reservation _applyPriceSetting(
    Reservation reservation,
    PriceSetting priceSetting,
    bool Function(DateTime date) isHoliday,
  ) {
    final calculatedPrice = priceSetting.calculatePrice(
      start: reservation.startTime,
      end: reservation.endTime,
      headCount: reservation.headCount,
      isAllDay: reservation.isAllDay,
      isHoliday: isHoliday,
    );

    return reservation.copyWith(
      priceSetting: priceSetting,
      holidayDates: reservation.holidayDatesWith(isHoliday),
      calculatedPrice: calculatedPrice,
      totalPrice: calculatedPrice + reservation.priceAdjustment,
    );
  }
}
