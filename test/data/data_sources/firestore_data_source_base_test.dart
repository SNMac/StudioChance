import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_chance/common/exceptions/reservation_exceptions.dart';
import 'package:studio_chance/data/data_sources/firestore_data_source_base.dart';
import 'package:studio_chance/data/data_sources/holiday_data_source.dart';
import 'package:studio_chance/data/data_sources/non_fatal_error_recorder.dart';
import 'package:studio_chance/data/data_sources/reservation_data_source.dart';
import 'package:studio_chance/data/data_sources/store_data_source.dart';
import 'package:studio_chance/data/data_sources/user_data_source.dart';

import '../../helpers/fake_firestore_helper.dart';
import '../../helpers/mocks.dart';

FirebaseException _firestoreError(String code) => FirebaseException(
  plugin: 'cloud_firestore',
  code: code,
  message: 'The query requires an index. You can create it here: https://…',
);

void main() {
  late List<({Object error, StackTrace stackTrace})> recorded;

  Future<void> record(Object error, StackTrace stackTrace, String _) async =>
      recorded.add((error: error, stackTrace: stackTrace));

  ReservationFirestoreDataSource reservationDataSource(
    NonFatalErrorRecorder recorder,
  ) => ReservationFirestoreDataSource(
    FakeFirestoreHelper.create(),
    recordNonFatalError: recorder,
  );

  setUp(() => recorded = []);

  group('인덱스가 없어 실패한 조회를 Crashlytics에 남긴다', () {
    final dataSources = <String, FirestoreDataSourceBase Function()>{
      '예약': () => reservationDataSource(record),
      '점포': () => StoreFirestoreDataSource(
        FakeFirestoreHelper.create(),
        MockFirebaseFunctions(),
        recordNonFatalError: record,
      ),
      '사용자': () => UserFirestoreDataSource(
        FakeFirestoreHelper.create(),
        recordNonFatalError: record,
      ),
      '공휴일': () => HolidayFirestoreDataSource(
        FakeFirestoreHelper.create(),
        recordNonFatalError: record,
      ),
    };
    for (final MapEntry(key: name, value: create) in dataSources.entries) {
      test(name, () {
        final error = _firestoreError('failed-precondition');

        create().handleFirestoreError(error, StackTrace.empty);

        // 인덱스를 만드는 링크가 원래 오류의 메시지에만 있다
        expect(recorded.single.error, same(error));
      });
    }
  });

  test('공통 메서드가 아니라 실패한 조회에서 시작하는 스택을 남긴다', () {
    reservationDataSource(record).handleFirestoreError(
      _firestoreError('failed-precondition'),
      StackTrace.empty,
    );

    final firstFrame = recorded.single.stackTrace.toString().split('\n').first;
    expect(firstFrame, contains('firestore_data_source_base_test.dart'));
  });

  test('네트워크·권한처럼 배포와 관계없는 오류는 남기지 않는다', () {
    final dataSource = reservationDataSource(record);

    for (final code in ['unavailable', 'permission-denied', 'aborted']) {
      dataSource.handleFirestoreError(_firestoreError(code), StackTrace.empty);
    }

    expect(recorded, isEmpty);
  });

  test('예상하지 못한 코드는 메시지를 빼고 남긴다', () {
    reservationDataSource(record).handleFirestoreError(
      FirebaseException(
        plugin: 'cloud_firestore',
        code: 'invalid-argument',
        message: 'stores/store-1/reservations/reservation-1',
      ),
      StackTrace.empty,
    );

    final recordedText = recorded.single.error.toString();
    expect(recordedText, contains('invalid-argument'));
    expect(recordedText, isNot(contains('store-1')));
  });

  group('문서를 읽지 못한 오류', () {
    test('실패한 필드를 찾을 수 있게 잡은 자리의 스택과 함께 남긴다', () {
      final stackTrace = StackTrace.fromString(
        '#0 _\$ReservationModelFromJson',
      );

      reservationDataSource(record)
          .handleFirestoreError(TypeError(), stackTrace);

      expect(recorded.single.error, isA<TypeError>());
      expect(recorded.single.stackTrace, same(stackTrace));
    });

    // 모르는 enum 값이나 형식이 어긋난 값의 오류 메시지에는 문서의 값이 들어 있다
    test('메시지에 섞인 문서의 값은 남기지 않는다', () {
      final dataSource = reservationDataSource(record);

      for (final error in [
        ArgumentError('`홍길동` is not one of the supported values'),
        const FormatException('Invalid date format', '홍길동'),
      ]) {
        dataSource.handleFirestoreError(error, StackTrace.empty);
      }

      expect(recorded, hasLength(2));
      expect(recorded.map((r) => '${r.error}').join(), isNot(contains('홍길동')));
    });

    test('이미 도메인 예외로 바꾼 오류는 다시 남기지 않는다', () {
      final dataSource = reservationDataSource(record);
      final exception = dataSource.handleFirestoreError(
        TypeError(),
        StackTrace.empty,
      );
      recorded.clear();

      dataSource.handleFirestoreError(exception, StackTrace.empty);

      expect(recorded, isEmpty);
    });
  });

  test('기록이 실패해도 원래 오류를 그대로 알린다', () async {
    final exception =
        reservationDataSource(
          (_, _, _) async => throw Exception('Crashlytics 오류'),
        ).handleFirestoreError(
          _firestoreError('failed-precondition'),
          StackTrace.empty,
        );
    await pumpEventQueue();

    expect(exception, isA<ReservationTransactionException>());
  });
}
