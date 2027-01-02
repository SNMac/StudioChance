import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_chance/common/exceptions/reservation_exceptions.dart';
import 'package:studio_chance/data/data_sources/reservation_data_source.dart';
import 'package:studio_chance/data/models/reservation_model.dart';
import 'package:studio_chance/common/enums/payment_method.dart';
import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/enums/user_role.dart';

import '../../helpers/fake_firestore_helper.dart';

ReservationModel _testReservation({
  String? id,
  required String storeId,
  DateTime? startTime,
  DateTime? endTime,
  String customerName = '홍길동',
  String customerPhone = '010-1234-5678',
  ReservationStatus status = ReservationStatus.confirmed,
  int totalPrice = 50000,
}) {
  return ReservationModel(
    id: id ?? FakeFirestoreHelper.generateId(),
    storeId: storeId,
    writerId: 'user-test',
    status: status,
    customerName: customerName,
    headCount: 2,
    customerPhone: customerPhone,
    memo: '테스트 메모',
    isAllDay: false,
    startTime: startTime ?? DateTime(2026, 6, 1, 10, 0),
    endTime: endTime ?? DateTime(2026, 6, 1, 12, 0),
    platform: ReservationPlatform.naver,
    paymentMethod: PaymentMethod.bankTransfer,
    calculatedPrice: 50000,
    priceAdjustment: 0,
    totalPrice: totalPrice,
    writerRole: UserRole.admin,
  );
}

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late ReservationFirestoreDataSource dataSource;
  const storeId = 'test-store';

  setUp(() {
    fakeFirestore = FakeFirestoreHelper.create();
    dataSource = ReservationFirestoreDataSource(fakeFirestore);
  });

  CollectionReference<Map<String, dynamic>> reservationsRef(String storeId) =>
      fakeFirestore
          .collection('stores')
          .doc(storeId)
          .collection('reservations');

  DocumentReference<Map<String, dynamic>> docRef(String storeId, String id) =>
      reservationsRef(storeId).doc(id);

  /// 고객 이름과 문서 ID가 [name]인 예약을 넣는다
  Future<void> seed(String name, DateTime start, DateTime end) =>
      dataSource.createReservation(
        _testReservation(
          id: name,
          storeId: storeId,
          customerName: name,
          startTime: start,
          endTime: end,
        ),
      );

  // =========================================================================
  // createReservation
  // =========================================================================

  group('createReservation', () {
    test('예약의 ID로 문서를 만든다', () async {
      final reservation = _testReservation(storeId: storeId);

      final result = await dataSource.createReservation(reservation);

      expect(result.id, reservation.id);
      expect(result.customerName, reservation.customerName);
      expect(result.storeId, storeId);
      // 점포 서브컬렉션 경로(stores/{storeId}/reservations/{id})에 저장되어야 한다
      final doc = await docRef(storeId, result.id).get();
      expect(doc.exists, true);
    });

    group('서버에는 저장됐는데 응답만 받지 못해 다시 저장하면', () {
      final createdAt = Timestamp.fromDate(DateTime(2026, 6, 1, 9));

      /// 앞서 저장된 예약. 서버는 [createdAt]과 [updatedAt]을 같은 시각으로 기록한다
      /// (fake는 필드마다 시각을 따로 구해 미세하게 다르므로 직접 넣는다)
      Future<ReservationModel> seedSaved({required Timestamp updatedAt}) async {
        final reservation = _testReservation(storeId: storeId);
        await docRef(storeId, reservation.id).set({
          ...reservation.toJson(),
          'createdAt': createdAt,
          'updatedAt': updatedAt,
        });
        return reservation;
      }

      Future<List<Object?>> savedNames() async {
        final saved = await reservationsRef(storeId).get();
        return saved.docs.map((d) => d.data()['customerName']).toList();
      }

      test('하나만 남고 나중 내용이 저장된다', () async {
        final reservation = await seedSaved(updatedAt: createdAt);

        await dataSource.createReservation(
          reservation.copyWith(customerName: '김철수'),
        );

        expect(await savedNames(), ['김철수']);
      });

      test('그 사이 다른 멤버가 고친 예약은 덮어쓰지 않고 알린다', () async {
        final reservation = await seedSaved(
          updatedAt: Timestamp.fromDate(DateTime(2026, 6, 1, 9, 1)),
        );

        await expectLater(
          dataSource.createReservation(
            reservation.copyWith(customerName: '김철수'),
          ),
          throwsA(isA<ReservationAlreadyModifiedException>()),
        );

        expect(await savedNames(), [reservation.customerName]);
      });
    });

    test(
      'TimestampConverter: startTime/endTime이 Timestamp로 저장되고 DateTime으로 복원된다',
      () async {
        final startTime = DateTime(2026, 6, 15, 9, 30);
        final endTime = DateTime(2026, 6, 15, 11, 0);
        final reservation = _testReservation(
          storeId: storeId,
          startTime: startTime,
          endTime: endTime,
        );

        final created = await dataSource.createReservation(reservation);
        final fetched = await dataSource.getReservation(storeId, created.id);

        expect(fetched?.startTime, startTime);
        expect(fetched?.endTime, endTime);
      },
    );
  });

  // =========================================================================
  // getReservation
  // =========================================================================

  group('getReservation', () {
    test('존재하는 예약을 반환한다', () async {
      final reservation = _testReservation(storeId: storeId);
      final created = await dataSource.createReservation(reservation);

      final result = await dataSource.getReservation(storeId, created.id);

      expect(result, isNotNull);
      expect(result!.id, created.id);
      expect(result.customerName, reservation.customerName);
      expect(result.headCount, reservation.headCount);
    });

    test('존재하지 않는 ID로 조회하면 null을 반환한다', () async {
      final result = await dataSource.getReservation(storeId, 'nonexistent-id');

      expect(result, isNull);
    });
  });

  // =========================================================================
  // 기간으로 예약 조회
  // =========================================================================

  // 통계는 시작 시각으로 집계한다. 홈 달력의 구독과 달리 걸친 예약은 넣지 않는다
  test(
    'getReservationsWithSource: start 이상 end 미만에 시작하는 예약만 시작 시각 순서로 준다',
    () async {
      for (final startTime in [
        DateTime(2026, 7),
        DateTime(2026, 6, 30, 23, 59),
        DateTime(2026, 6),
        DateTime(2026, 5, 31, 23, 59),
      ]) {
        await dataSource.createReservation(
          _testReservation(
            storeId: storeId,
            startTime: startTime,
            endTime: startTime.add(const Duration(hours: 2)),
          ),
        );
      }

      final result = await dataSource.getReservationsWithSource(
        storeId,
        DateTime(2026, 6),
        DateTime(2026, 7),
      );

      expect(result.reservations.map((r) => r.startTime), [
        DateTime(2026, 6),
        DateTime(2026, 6, 30, 23, 59),
      ]);
    },
  );

  // =========================================================================
  // getOverlappingReservations
  // =========================================================================

  group('getOverlappingReservations', () {
    Future<List<String>> overlappingNames() async => [
      for (final r in await dataSource.getOverlappingReservations(
        storeId,
        DateTime(2026, 6, 10, 10),
        DateTime(2026, 6, 10, 12),
      ))
        r.customerName,
    ];

    test('먼저 시작해 아직 끝나지 않은 예약까지 겹치는 예약을 모두 반환한다', () async {
      await seed(
        '안쪽',
        DateTime(2026, 6, 10, 11),
        DateTime(2026, 6, 10, 11, 30),
      );
      await seed('전날부터', DateTime(2026, 6, 9, 22), DateTime(2026, 6, 10, 11));
      await seed('며칠', DateTime(2026, 6, 8), DateTime(2026, 6, 12));

      expect(await overlappingNames(), unorderedEquals(['안쪽', '전날부터', '며칠']));
    });

    test('시작할 때 끝나거나 끝날 때 시작하는 예약은 반환하지 않는다', () async {
      await seed('앞', DateTime(2026, 6, 10, 8), DateTime(2026, 6, 10, 10));
      await seed('뒤', DateTime(2026, 6, 10, 12), DateTime(2026, 6, 10, 14));

      expect(await overlappingNames(), isEmpty);
    });
  });

  // =========================================================================
  // watchReservationsByDateRange
  // =========================================================================

  group('watchReservationsByDateRange', () {
    Future<List<String>> namesInJune() async => [
      for (final r
          in await dataSource
              .watchReservationsByDateRange(
                storeId,
                DateTime(2026, 6),
                DateTime(2026, 7),
              )
              .first)
        r.customerName,
    ];

    test('그 기간에 걸친 예약을 모두 시작 시각 순서로 준다', () async {
      await seed('당일', DateTime(2026, 6, 10, 10), DateTime(2026, 6, 10, 12));
      await seed('다음 달까지', DateTime(2026, 6, 30), DateTime(2026, 7, 2));
      await seed('지난달부터', DateTime(2026, 5, 31, 22), DateTime(2026, 6, 1, 2));
      await seed('몇 달 내내', DateTime(2026, 2), DateTime(2026, 9));

      expect(await namesInJune(), ['몇 달 내내', '지난달부터', '당일', '다음 달까지']);
    });

    test('1일 0시에 끝난 예약과 다음 달 1일 0시에 시작하는 예약은 넣지 않는다', () async {
      await seed('지난달', DateTime(2026, 5, 31, 22), DateTime(2026, 6));
      await seed('다음 달', DateTime(2026, 7), DateTime(2026, 7, 1, 2));
      await seed('첫날', DateTime(2026, 6), DateTime(2026, 6, 1, 2));
      await seed('마지막 날', DateTime(2026, 6, 30, 22), DateTime(2026, 7));

      expect(await namesInJune(), ['첫날', '마지막 날']);
    });

    test('파싱 실패 시 도메인 예외로 변환되어 스트림 에러로 방출된다', () async {
      // customerName 등 필수 필드가 없는 손상된 문서를 직접 주입하여
      // ReservationModel.fromJson이 TypeError를 던지도록 유도한다.
      await docRef(storeId, 'broken-doc').set({
        'startTime': Timestamp.fromDate(DateTime(2026, 6, 15, 10)),
        'endTime': Timestamp.fromDate(DateTime(2026, 6, 15, 12)),
      });

      final stream = dataSource.watchReservationsByDateRange(
        storeId,
        DateTime(2026, 6, 1),
        DateTime(2026, 7, 1),
      );

      await expectLater(
        stream,
        emitsError(isA<ReservationDataParsingException>()),
      );
    });

    // 새 버전이 추가한 결제 수단을 이전 버전이 읽는 경우다. json_serializable은 TypeError가 아니라
    // ArgumentError를 던진다
    test('모르는 enum 값이 담긴 문서도 파싱 오류로 알린다', () async {
      final reservation = _testReservation(storeId: storeId);
      await docRef(
        storeId,
        reservation.id,
      ).set({...reservation.toJson(), 'paymentMethod': 'ADDED_LATER'});

      await expectLater(
        dataSource.watchReservationsByDateRange(
          storeId,
          DateTime(2026, 6, 1),
          DateTime(2026, 7, 1),
        ),
        emitsError(isA<ReservationDataParsingException>()),
      );
    });

    test('스트림 에러 전파 시 원본 StackTrace(파싱 실패 지점)가 보존된다', () async {
      // handleFirestoreError가 새 스택트레이스로 throw하지 않고
      // Error.throwWithStackTrace로 원본 StackTrace를 그대로 전달하는지 검증한다.
      await docRef(storeId, 'broken-doc').set({
        'startTime': Timestamp.fromDate(DateTime(2026, 6, 15, 10)),
        'endTime': Timestamp.fromDate(DateTime(2026, 6, 15, 12)),
      });

      final stream = dataSource.watchReservationsByDateRange(
        storeId,
        DateTime(2026, 6, 1),
        DateTime(2026, 7, 1),
      );

      StackTrace? capturedStackTrace;
      try {
        await stream.first;
        fail('예외가 발생해야 합니다');
      } catch (_, st) {
        capturedStackTrace = st;
      }

      // 원본 StackTrace라면 fromJson 파싱 실패 지점의 프레임을 포함해야 한다.
      // handleFirestoreError 내부 throw 지점에서 새로 생성된 스택트레이스라면
      // 이 프레임은 남아있지 않는다.
      expect(capturedStackTrace.toString(), contains('ReservationModel'));
    });
  });

  // =========================================================================
  // updateReservation
  // =========================================================================

  group('updateReservation', () {
    test('지정 필드를 업데이트한다', () async {
      final reservation = _testReservation(storeId: storeId);
      final created = await dataSource.createReservation(reservation);

      await dataSource.updateReservation(storeId, created.id, {
        'customerName': '김영희',
        'headCount': 5,
      });

      final updated = await dataSource.getReservation(storeId, created.id);
      expect(updated?.customerName, '김영희');
      expect(updated?.headCount, 5);
      // update가 set(덮어쓰기)으로 바뀌면 지정하지 않은 필드가 사라진다
      expect(updated?.customerPhone, reservation.customerPhone);
      expect(updated?.memo, reservation.memo);
      expect(updated?.totalPrice, reservation.totalPrice);
    });

    test('덮어써도 되는지를 지금 저장된 예약으로 판단하고, 안 되면 저장하지 않고 알린다', () async {
      final created = await dataSource.createReservation(
        _testReservation(storeId: storeId),
      );
      await dataSource.updateReservation(storeId, created.id, {
        'customerName': '다른 멤버가 고친 이름',
      });
      ReservationModel? judged;

      await expectLater(
        dataSource.updateReservation(
          storeId,
          created.id,
          {'customerName': '김철수'},
          canOverwrite: (current) {
            judged = current;
            return false;
          },
        ),
        throwsA(isA<ReservationUpdateConflictException>()),
      );

      expect(judged?.id, created.id);
      expect(judged?.customerName, '다른 멤버가 고친 이름');
      final saved = await dataSource.getReservation(storeId, created.id);
      expect(saved?.customerName, '다른 멤버가 고친 이름');
    });

    test('그 사이 지워진 예약이면 ReservationNotFoundException을 던지고 만들지 않는다', () async {
      await expectLater(
        dataSource.updateReservation(storeId, 'deleted', {
          'customerName': '김철수',
        }, canOverwrite: (_) => true),
        throwsA(isA<ReservationNotFoundException>()),
      );

      expect(await dataSource.getReservation(storeId, 'deleted'), isNull);
    });
  });

  // =========================================================================
  // moveReservation
  // =========================================================================

  group('moveReservation', () {
    const toStoreId = 'other-store';

    test('새 점포에 같은 id로 문서를 만들고 원래 점포의 문서를 삭제한다', () async {
      final created = await dataSource.createReservation(
        _testReservation(storeId: storeId),
      );
      final originalCreatedAt = (await docRef(
        storeId,
        created.id,
      ).get()).data()!['createdAt'];

      await dataSource.moveReservation(
        storeId,
        created.copyWith(
          storeId: toStoreId,
          writerId: 'user-mover',
          writerRole: UserRole.staff,
          memo: '이동 후 메모',
        ),
        canOverwrite: (_) => true,
      );

      expect((await docRef(storeId, created.id).get()).exists, false);
      final moved = (await docRef(toStoreId, created.id).get()).data()!;
      expect(moved['storeId'], toStoreId);
      expect(moved['writerId'], 'user-mover');
      expect(moved['writerRole'], 'STAFF');
      expect(moved['memo'], '이동 후 메모');
      // 생성 시각은 원래 예약의 것을 유지한다
      expect(moved['createdAt'], originalCreatedAt);
    });

    // 서버에서는 옮겼는데 응답만 받지 못하면 앱은 실패로 알고 다시 옮긴다
    group('이미 옮긴 예약을 다시 옮길 때', () {
      late ReservationModel created;
      late ReservationModel moving;

      setUp(() async {
        created = await dataSource.createReservation(
          _testReservation(storeId: storeId),
        );
        moving = created.copyWith(storeId: toStoreId, memo: '옮기며 고친 메모');
        await dataSource.moveReservation(
          storeId,
          moving,
          canOverwrite: (_) => true,
        );
      });

      test('옮긴 내용 그대로면 성공하고 예약은 그대로다', () async {
        final moved = await dataSource.getReservation(toStoreId, created.id);

        await dataSource.moveReservation(
          storeId,
          moving,
          // 원래 문서가 있을 때만 쓰는 판단이다
          canOverwrite: (_) => false,
        );

        expect((await docRef(storeId, created.id).get()).exists, false);
        // 생성 시각도 같아야 한다
        expect(await dataSource.getReservation(toStoreId, created.id), moved);
      });

      // 수정해도 작성자는 그대로라 작성자만 보면 알 수 없다
      test('그 사이 다른 멤버가 고쳤으면 덮어쓰지 않고 알린다', () async {
        await dataSource.updateReservation(toStoreId, created.id, {
          'memo': '다른 멤버가 고친 메모',
        });

        await expectLater(
          dataSource.moveReservation(
            storeId,
            moving,
            canOverwrite: (_) => false,
          ),
          throwsA(isA<ReservationUpdateConflictException>()),
        );

        final kept = await dataSource.getReservation(toStoreId, created.id);
        expect(kept?.memo, '다른 멤버가 고친 메모');
      });

      // 원래 문서가 있을 때는 창을 열 때의 내용과 같으면 덮어쓴다. 옮긴 뒤에는 누가 되돌린 것이다
      test('다른 멤버가 옮기기 전 내용으로 되돌렸어도 덮어쓰지 않고 알린다', () async {
        await dataSource.updateReservation(toStoreId, created.id, {
          'memo': created.memo,
        });

        await expectLater(
          dataSource.moveReservation(
            storeId,
            moving,
            canOverwrite: (_) => true,
          ),
          throwsA(isA<ReservationUpdateConflictException>()),
        );

        final kept = await dataSource.getReservation(toStoreId, created.id);
        expect(kept?.memo, created.memo);
      });

      // 남이 고친 것과 구별할 수 없다. 같은 점포에서 고칠 때도 충돌로 알린다
      test('내용을 더 고쳤으면 저장하지 않고 알린다', () async {
        await expectLater(
          dataSource.moveReservation(
            storeId,
            moving.copyWith(memo: '더 고친 메모'),
            canOverwrite: (_) => false,
          ),
          throwsA(isA<ReservationUpdateConflictException>()),
        );

        final kept = await dataSource.getReservation(toStoreId, created.id);
        expect(kept?.memo, moving.memo);
      });
    });

    // Rules는 작성자를 바꾸는 저장을 거부한다. 권한 오류 대신 먼저 바뀐 것을 알린다
    test('다른 멤버가 먼저 옮긴 예약이면 내용이 같아도 덮어쓰지 않고 알린다', () async {
      final created = await dataSource.createReservation(
        _testReservation(storeId: storeId),
      );
      await dataSource.moveReservation(
        storeId,
        created.copyWith(storeId: toStoreId, writerId: 'user-first'),
        canOverwrite: (_) => true,
      );

      await expectLater(
        dataSource.moveReservation(
          storeId,
          created.copyWith(storeId: toStoreId, writerId: 'user-second'),
          canOverwrite: (_) => true,
        ),
        throwsA(isA<ReservationUpdateConflictException>()),
      );

      final kept = await dataSource.getReservation(toStoreId, created.id);
      expect(kept?.writerId, 'user-first');
    });

    test('덮어쓰면 안 되는 예약이면 옮기지 않고 알린다', () async {
      final created = await dataSource.createReservation(
        _testReservation(storeId: storeId),
      );
      ReservationModel? judged;

      await expectLater(
        dataSource.moveReservation(
          storeId,
          created.copyWith(storeId: toStoreId, memo: '이동 후 메모'),
          canOverwrite: (current) {
            judged = current;
            return false;
          },
        ),
        throwsA(isA<ReservationUpdateConflictException>()),
      );

      expect(judged?.memo, created.memo);
      final kept = await dataSource.getReservation(storeId, created.id);
      expect(kept?.memo, created.memo);
      expect((await docRef(toStoreId, created.id).get()).exists, false);
    });

    test(
      '두 점포 모두에 문서가 없으면 ReservationNotFoundException을 던지고 아무것도 만들지 않는다',
      () async {
        final missing = _testReservation(storeId: toStoreId);

        await expectLater(
          dataSource.moveReservation(
            storeId,
            missing,
            canOverwrite: (_) => true,
          ),
          throwsA(isA<ReservationNotFoundException>()),
        );
        expect((await docRef(toStoreId, missing.id).get()).exists, false);
      },
    );
  });

  // =========================================================================
  // deleteReservation
  // =========================================================================

  group('deleteReservation', () {
    test('예약 문서를 삭제하면 Firestore에서 문서가 사라진다', () async {
      final reservation = _testReservation(storeId: storeId);
      final created = await dataSource.createReservation(reservation);

      await dataSource.deleteReservation(storeId, created.id);

      final doc = await docRef(storeId, created.id).get();
      expect(doc.exists, false);
    });

    // 알리지 않으면 예약이 다른 점포로 옮겨졌는데도 지운 것처럼 보인다
    test('그 점포에 예약이 없으면 ReservationNotFoundException을 던진다', () async {
      final moved = await dataSource.createReservation(
        _testReservation(storeId: 'other-store'),
      );

      await expectLater(
        dataSource.deleteReservation(storeId, moved.id),
        throwsA(isA<ReservationNotFoundException>()),
      );

      expect(
        await dataSource.getReservation('other-store', moved.id),
        isNotNull,
      );
    });
  });

  // =========================================================================
  // getConfirmedTotals
  // =========================================================================

  group('getConfirmedTotals', () {
    final june = DateTime(2026, 6);
    final july = DateTime(2026, 7);

    test('기간 안의 확정 예약만 세고 최종 요금을 더한다', () async {
      for (final (startTime, status, totalPrice) in [
        (DateTime(2026, 5, 31, 23, 59), ReservationStatus.confirmed, 1),
        (DateTime(2026, 6), ReservationStatus.confirmed, 30000),
        (DateTime(2026, 6, 30, 23, 59), ReservationStatus.confirmed, 45000),
        (DateTime(2026, 6, 15), ReservationStatus.pending, 700),
        (DateTime(2026, 6, 15), ReservationStatus.canceled, 800),
        (DateTime(2026, 7), ReservationStatus.confirmed, 2),
      ]) {
        await dataSource.createReservation(
          _testReservation(
            storeId: storeId,
            startTime: startTime,
            endTime: startTime.add(const Duration(hours: 1)),
            status: status,
            totalPrice: totalPrice,
          ),
        );
      }

      final totals = await dataSource.getConfirmedTotals(storeId, june, july);

      expect(totals.count, 2);
      expect(totals.totalPrice, 75000);
    });

    test('확정 예약이 없으면 0건 0원이다', () async {
      final totals = await dataSource.getConfirmedTotals(storeId, june, july);

      expect(totals.count, 0);
      expect(totals.totalPrice, 0);
    });
  });

  // =========================================================================
  // getReservationCountByCustomer
  // =========================================================================

  group('getReservationCountByCustomer', () {
    test('동일 고객의 예약 수를 반환한다', () async {
      const customerName = '홍길동';
      const customerPhone = '010-1111-2222';

      await dataSource.createReservation(
        _testReservation(
          storeId: storeId,
          customerName: customerName,
          customerPhone: customerPhone,
          startTime: DateTime(2026, 6, 1),
          endTime: DateTime(2026, 6, 1, 2),
        ),
      );
      await dataSource.createReservation(
        _testReservation(
          storeId: storeId,
          customerName: customerName,
          customerPhone: customerPhone,
          startTime: DateTime(2026, 6, 5),
          endTime: DateTime(2026, 6, 5, 2),
        ),
      );

      final count = await dataSource.getReservationCountByCustomer(
        storeId,
        customerName,
        customerPhone,
      );

      expect(count, 2);
    });

    test('다른 고객의 예약은 집계에 포함되지 않는다', () async {
      await dataSource.createReservation(
        _testReservation(
          storeId: storeId,
          customerName: '다른고객',
          customerPhone: '010-9999-8888',
        ),
      );

      final count = await dataSource.getReservationCountByCustomer(
        storeId,
        '홍길동',
        '010-1111-2222',
      );

      expect(count, 0);
    });
  });

  // =========================================================================
  // 오프라인
  // =========================================================================

  group('오프라인이면 저장하지 않고 네트워크 오류로 실패한다', () {
    late OfflineFakeFirestore offlineFirestore;
    late ReservationModel saved;

    setUp(() async {
      offlineFirestore = OfflineFakeFirestore();
      dataSource = ReservationFirestoreDataSource(offlineFirestore);
      saved = await dataSource.createReservation(
        _testReservation(storeId: storeId),
      );
    });

    final writes = <String, Future<void> Function()>{
      '등록': () =>
          dataSource.createReservation(_testReservation(storeId: storeId)),
      '수정': () => dataSource.updateReservation(storeId, saved.id, {
        'customerName': '김철수',
      }),
      '삭제': () => dataSource.deleteReservation(storeId, saved.id),
      '점포 이동': () => dataSource.moveReservation(
        storeId,
        saved.copyWith(storeId: 'other-store'),
        canOverwrite: (_) => true,
      ),
    };
    for (final MapEntry(key: name, value: write) in writes.entries) {
      test(name, () async {
        await offlineFirestore
            .expectNotWrittenOffline<ReservationNetworkException>(write);
      });
    }
  });
}
