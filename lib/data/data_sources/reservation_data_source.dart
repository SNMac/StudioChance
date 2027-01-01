import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/exceptions/reservation_exceptions.dart';
import 'package:studio_chance/data/data_sources/firestore_data_source_base.dart';
import 'package:studio_chance/data/models/reservation_model.dart';

part 'reservation_data_source.g.dart';

abstract interface class ReservationDataSource {
  /// 예약 생성
  ///
  /// Firestore 경로: `stores/{storeId}/reservations/{reservationId}`
  ///
  /// [reservation].id를 문서 ID로 쓴다. 저장됐는데 응답만 받지 못해 다시 저장해도
  /// 같은 문서에 쓰므로 예약이 두 개가 되지 않는다. 그 사이 다른 멤버가 고친 예약이면
  /// 덮어쓰지 않고 [ReservationAlreadyModifiedException]을 던진다.
  Future<ReservationModel> createReservation(ReservationModel reservation);

  /// 예약 단일 조회
  Future<ReservationModel?> getReservation(
    String storeId,
    String reservationId,
  );

  /// [start] 이상 [end] 미만에 시작하는 예약 목록과 어디서 온 결과인지를 조회
  ///
  /// 서버에 닿지 못하면 Firestore가 기기에 저장해 둔 예약으로 답하며 `isFromCache`가
  /// true다. 이 기기에서 불러온 적 없는 예약은 빠져 있다.
  Future<({List<ReservationModel> reservations, bool isFromCache})>
  getReservationsWithSource(String storeId, DateTime start, DateTime end);

  /// 이용 시간이 [start]~[end]와 겹치는 예약 목록 조회
  ///
  /// [getReservationsWithSource]와 달리 [start] 전에 시작해 아직 끝나지 않은 예약도 반환한다.
  /// [start]에 끝나거나 [end]에 시작하는 예약은 겹치지 않는다.
  ///
  /// 겹치는 예약이 없다고 잘못 판단하지 않도록, 서버에 닿지 못하면 기기에 있는 예약으로 답하지
  /// 않고 [ReservationNetworkException]을 던진다.
  /// `firestore.indexes.json`의 reservations 복합 인덱스가 필요하다.
  Future<List<ReservationModel>> getOverlappingReservations(
    String storeId,
    DateTime start,
    DateTime end,
  );

  /// 이용 시간이 [start]~[end]와 겹치는 예약을 시작 시각 순서로 실시간 구독
  ///
  /// [start] 전에 시작해 아직 끝나지 않은 예약도 넣는다. [start]에 끝나거나 [end]에 시작하는
  /// 예약은 넣지 않는다. Firestore 변경 시 즉시 방출됩니다.
  /// `firestore.indexes.json`의 reservations 복합 인덱스가 필요하다.
  Stream<List<ReservationModel>> watchReservationsByDateRange(
    String storeId,
    DateTime start,
    DateTime end,
  );

  /// 예약 정보 수정
  ///
  /// [canOverwrite]는 지금 저장된 예약에 덮어써도 되는지 판단한다. false면 다른 멤버가 먼저
  /// 고친 것이므로 [ReservationUpdateConflictException]을 던지고 쓰지 않는다. null이면 확인하지 않는다.
  Future<void> updateReservation(
    String storeId,
    String reservationId,
    Map<String, dynamic> data, {
    bool Function(ReservationModel current)? canOverwrite,
  });

  /// 예약을 다른 점포로 이동
  ///
  /// [fromStoreId] 점포의 문서를 지우고 [reservation].storeId 점포에 같은 id로 새로 만든다.
  /// 생성 시각은 원래 값을 유지한다.
  ///
  /// 원래 문서가 없고 옮길 점포에 있으면, 옮겼는데 응답만 받지 못해 다시 부른 것으로 보고
  /// 새 내용만 저장한다. 다만 옮긴 사람(작성자)이 다르면 다른 멤버가 먼저 옮긴 것이므로
  /// [ReservationUpdateConflictException]을 던진다. 둘 다 없으면 [ReservationNotFoundException]을 던진다.
  ///
  /// [canOverwrite]는 [updateReservation]과 같고, 원래 문서가 있을 때만 확인한다.
  Future<void> moveReservation(
    String fromStoreId,
    ReservationModel reservation, {
    required bool Function(ReservationModel current) canOverwrite,
  });

  /// 예약 삭제
  ///
  /// [storeId] 점포에 예약이 없으면 [ReservationNotFoundException]을 던진다. 이미 지워졌거나 다른
  /// 점포로 옮겨진 것인데, Firestore는 없는 문서를 지워도 성공으로 처리해 직접 확인한다.
  Future<void> deleteReservation(String storeId, String reservationId);

  /// 동일 고객(예약자명 + 연락처)의 해당 점포 예약 수 조회
  Future<int> getReservationCountByCustomer(
    String storeId,
    String customerName,
    String customerPhone,
  );

  /// 기간 안의 확정 예약 건수와 최종 요금(`totalPrice`) 합
  ///
  /// [start] 이상 [end] 미만의 startTime을 가진 예약을 센다. 문서를 내려받지 않는 집계
  /// 쿼리라 읽기가 적지만, 서버에서만 답하므로 오프라인이면 실패한다.
  /// `firestore.indexes.json`의 reservations 복합 인덱스가 필요하다.
  Future<({int count, int totalPrice})> getConfirmedTotals(
    String storeId,
    DateTime start,
    DateTime end,
  );
}

class ReservationFirestoreDataSource extends FirestoreDataSourceBase
    implements ReservationDataSource {
  final FirebaseFirestore _firestore;

  ReservationFirestoreDataSource(this._firestore, {super.recordNonFatalError});

  @override
  String get errorLogTag => 'Reservation Firestore Error';

  @override
  bool isDomainException(Object e) => e is ReservationException;

  @override
  Exception buildParsingException(String message) =>
      ReservationDataParsingException(message: message);

  @override
  Exception mapFirebaseCode(String code, String message) => switch (code) {
    'permission-denied' || 'unauthenticated' =>
      ReservationPermissionDeniedException(message: message, code: code),
    'not-found' => ReservationNotFoundException(message: message, code: code),
    'resource-exhausted' => ReservationResourceExhaustedException(
      message: message,
      code: code,
    ),
    'unavailable' || 'deadline-exceeded' => ReservationNetworkException(
      message: message,
      code: code,
    ),
    'aborted' || 'failed-precondition' => ReservationTransactionException(
      message: message,
      code: code,
    ),
    'cancelled' => ReservationCancelledException(message: message, code: code),
    _ => ReservationUnknownException(message: message, code: code),
  };

  CollectionReference<Map<String, dynamic>> _reservationsRef(String storeId) {
    return _firestore
        .collection('stores')
        .doc(storeId)
        .collection('reservations');
  }

  /// 고치거나 옮기려는 예약이 있고 [canOverwrite]가 받아들이는지 확인한다
  void _checkOverwritable(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    bool Function(ReservationModel current) canOverwrite,
  ) {
    final data = snapshot.data();
    if (data == null) {
      throw ReservationNotFoundException(
        message: '수정할 예약을 찾을 수 없습니다. id: ${snapshot.id}',
      );
    }
    data['id'] = snapshot.id;
    if (!canOverwrite(ReservationModel.fromJson(data))) {
      throw ReservationUpdateConflictException(
        message: '예약 창을 연 뒤 예약이 바뀌었습니다. id: ${snapshot.id}',
      );
    }
  }

  @override
  Future<ReservationModel> createReservation(
    ReservationModel reservation,
  ) async {
    try {
      final docRef = _reservationsRef(reservation.storeId).doc(reservation.id);

      final json = reservation.toJson();
      json['createdAt'] = FieldValue.serverTimestamp();
      json['updatedAt'] = FieldValue.serverTimestamp();

      await _firestore.runTransaction((tx) async {
        final saved = (await tx.get(docRef)).data();
        // 등록할 때는 두 시각이 같고, 고치면 updatedAt만 바뀐다
        if (saved != null && saved['createdAt'] != saved['updatedAt']) {
          throw ReservationAlreadyModifiedException(
            message: '이미 저장된 뒤 수정된 예약입니다. id: ${reservation.id}',
          );
        }
        tx.set(docRef, json);
      }, maxAttempts: serverWriteMaxAttempts);

      return reservation;
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<ReservationModel?> getReservation(
    String storeId,
    String reservationId,
  ) async {
    try {
      final docSnapshot = await _reservationsRef(storeId)
          .doc(reservationId)
          .get();

      if (docSnapshot.exists && docSnapshot.data() != null) {
        final data = docSnapshot.data()!;
        data['id'] = docSnapshot.id;
        return ReservationModel.fromJson(data);
      }
      return null;
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<({List<ReservationModel> reservations, bool isFromCache})>
  getReservationsWithSource(
    String storeId,
    DateTime start,
    DateTime end,
  ) async {
    try {
      final querySnapshot = await _reservationsRef(storeId)
          .where('startTime', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('startTime', isLessThan: Timestamp.fromDate(end))
          .orderBy('startTime')
          .get();

      return (
        reservations: querySnapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return ReservationModel.fromJson(data);
        }).toList(),
        isFromCache: querySnapshot.metadata.isFromCache,
      );
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<List<ReservationModel>> getOverlappingReservations(
    String storeId,
    DateTime start,
    DateTime end,
  ) async {
    try {
      final querySnapshot = await _reservationsRef(storeId)
          .where('endTime', isGreaterThan: Timestamp.fromDate(start))
          .where('startTime', isLessThan: Timestamp.fromDate(end))
          // 인덱스에서 훑는 양은 첫 정렬 필드의 조건만 줄인다. startTime을 앞에 두면 계속 쌓이는
          // 지난 예약을 저장할 때마다 모두 훑는다
          .orderBy('endTime')
          .orderBy('startTime')
          .get(const GetOptions(source: Source.server));

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return ReservationModel.fromJson(data);
      }).toList();
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Stream<List<ReservationModel>> watchReservationsByDateRange(
    String storeId,
    DateTime start,
    DateTime end,
  ) {
    return _reservationsRef(storeId)
        .where('endTime', isGreaterThan: Timestamp.fromDate(start))
        .where('startTime', isLessThan: Timestamp.fromDate(end))
        // 정렬 순서의 이유는 getOverlappingReservations와 같다
        .orderBy('endTime')
        .orderBy('startTime')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) {
                  final data = doc.data();
                  data['id'] = doc.id;
                  return ReservationModel.fromJson(data);
                }).toList()
                // 달력은 온종일 이어지는 예약들의 좌우 순서를 이 목록의 순서로 정한다. 종료 시각
                // 순서로 두면 날마다 좌우가 바뀐다
                ..sort((a, b) {
                  final byStart = a.startTime.compareTo(b.startTime);
                  return byStart != 0 ? byStart : a.id.compareTo(b.id);
                }),
        )
        .handleError((Object e, StackTrace stackTrace) {
          Error.throwWithStackTrace(
            handleFirestoreError(e, stackTrace),
            stackTrace,
          );
        });
  }

  @override
  Future<void> updateReservation(
    String storeId,
    String reservationId,
    Map<String, dynamic> data, {
    bool Function(ReservationModel current)? canOverwrite,
  }) async {
    try {
      final updates = Map<String, dynamic>.from(data);
      updates['updatedAt'] = FieldValue.serverTimestamp();

      final docRef = _reservationsRef(storeId).doc(reservationId);
      await _firestore.runTransaction((tx) async {
        if (canOverwrite != null) {
          _checkOverwritable(await tx.get(docRef), canOverwrite);
        }
        tx.update(docRef, updates);
      }, maxAttempts: serverWriteMaxAttempts);
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<void> moveReservation(
    String fromStoreId,
    ReservationModel reservation, {
    required bool Function(ReservationModel current) canOverwrite,
  }) async {
    try {
      final fromRef = _reservationsRef(fromStoreId).doc(reservation.id);
      final toRef = _reservationsRef(reservation.storeId).doc(reservation.id);

      // 삭제와 생성 중 하나만 반영되면 예약이 사라지거나 두 점포에 중복되므로 트랜잭션으로 묶는다
      await _firestore.runTransaction((tx) async {
        final fromDoc = await tx.get(fromRef);
        final currentDoc = fromDoc.exists ? fromDoc : await tx.get(toRef);
        if (!currentDoc.exists) {
          throw ReservationNotFoundException(
            message: '이동할 예약을 찾을 수 없습니다. id: ${reservation.id}',
          );
        }

        _checkOverwritable(
          currentDoc,
          fromDoc.exists
              ? canOverwrite
              // Rules는 작성자를 바꾸는 저장을 거부하므로 권한 오류가 나기 전에 확인한다
              : (moved) => moved.writerId == reservation.writerId,
        );

        final json = reservation.toJson();
        json['createdAt'] = currentDoc.data()?['createdAt'];
        json['updatedAt'] = FieldValue.serverTimestamp();

        tx.set(toRef, json);
        if (fromDoc.exists) tx.delete(fromRef);
      }, maxAttempts: serverWriteMaxAttempts);
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<void> deleteReservation(String storeId, String reservationId) async {
    try {
      final docRef = _reservationsRef(storeId).doc(reservationId);
      await _firestore.runTransaction((tx) async {
        if (!(await tx.get(docRef)).exists) {
          throw ReservationNotFoundException(
            message: '삭제할 예약을 찾을 수 없습니다. id: $reservationId',
          );
        }
        tx.delete(docRef);
      }, maxAttempts: serverWriteMaxAttempts);
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<int> getReservationCountByCustomer(
    String storeId,
    String customerName,
    String customerPhone,
  ) async {
    try {
      final snapshot = await _reservationsRef(storeId)
          .where('customerName', isEqualTo: customerName)
          .where('customerPhone', isEqualTo: customerPhone)
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }

  @override
  Future<({int count, int totalPrice})> getConfirmedTotals(
    String storeId,
    DateTime start,
    DateTime end,
  ) async {
    try {
      final snapshot = await _reservationsRef(storeId)
          .where('status', isEqualTo: ReservationStatus.confirmed.jsonValue)
          .where('startTime', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('startTime', isLessThan: Timestamp.fromDate(end))
          .aggregate(count(), sum('totalPrice'))
          .get();
      return (
        count: snapshot.count ?? 0,
        totalPrice: snapshot.getSum('totalPrice')?.round() ?? 0,
      );
    } catch (e, stackTrace) {
      throw handleFirestoreError(e, stackTrace);
    }
  }
}

@Riverpod(keepAlive: true)
ReservationDataSource reservationDataSource(Ref ref) {
  return ReservationFirestoreDataSource(FirebaseFirestore.instance);
}
