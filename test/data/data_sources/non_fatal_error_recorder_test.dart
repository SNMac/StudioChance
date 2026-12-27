import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_chance/common/exceptions/auth_exceptions.dart';
import 'package:studio_chance/data/data_sources/non_fatal_error_recorder.dart';

void main() {
  group('같은 오류는 한 번만 남긴다', () {
    late List<String> recorded;
    late NonFatalErrorRecorder record;

    StackTrace stackAt(String frame) =>
        StackTrace.fromString('$frame\n#1 main');

    setUp(() {
      recorded = [];
      record = recordingOncePerError((error, _, reason) async {
        recorded.add('$reason: $error');
      });
    });

    test('다시 시도하며 되풀이된 오류는 건너뛴다', () async {
      for (var i = 0; i < 3; i++) {
        await record(TypeError(), stackAt('#0 A.fromJson'), '예약');
      }

      expect(recorded, hasLength(1));
    });

    test('메시지가 같아도 실패한 자리나 이유가 다르면 남긴다', () async {
      await record(TypeError(), stackAt('#0 A.fromJson'), '예약');
      await record(TypeError(), stackAt('#0 B.fromJson'), '예약');
      await record(TypeError(), stackAt('#0 A.fromJson'), '점포');

      expect(recorded, hasLength(3));
    });
  });

  group('RedactedError', () {
    test('원래 메시지를 담지 않는다', () {
      for (final error in <Object>[
        const FormatException('Unexpected character', '홍길동 010-1234-5678'),
        ArgumentError.value('홍길동'),
        AuthUnknownException(message: '홍길동', code: 'unknown'),
        FirebaseException(plugin: 'p', code: 'internal', message: '홍길동'),
      ]) {
        expect(RedactedError(error).toString(), isNot(contains('홍길동')));
      }
    });

    test('원인을 가릴 수 있게 종류와 코드를 담는다', () {
      expect(
        RedactedError(
          FirebaseException(plugin: 'cloud_firestore', code: 'internal'),
        ).toString(),
        'FirebaseException (cloud_firestore/internal)',
      );
      expect(
        RedactedError(AuthUnknownException(message: '', code: 'unknown'))
            .toString(),
        'AuthUnknownException (unknown)',
      );
    });
  });
}
