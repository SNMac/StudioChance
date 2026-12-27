import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/exceptions/ocr_exceptions.dart';
import 'package:studio_chance/data/repositories/reservation_ocr_repository_impl.dart';

import '../../helpers/either_expectations.dart';
import '../../helpers/mocks.dart';

void main() {
  late MockGeminiDataSource gemini;
  late bool isOffline;
  late List<Object> recorded;
  late ReservationOcrRepositoryImpl repository;

  setUpAll(() => registerFallbackValue(Uint8List(0)));

  setUp(() {
    gemini = MockGeminiDataSource();
    isOffline = false;
    recorded = [];
    repository = ReservationOcrRepositoryImpl(
      geminiDataSource: gemini,
      isOffline: () async => isOffline,
      recordNonFatalError: (error, _, _) async => recorded.add(error),
    );
  });

  Future<Exception> failWith(Object error) async {
    when(
      () => gemini.analyzeReservationImage(
        any(),
        storeSpaceMap: any(named: 'storeSpaceMap'),
      ),
    ).thenThrow(error);
    return expectLeft(await repository.analyzeReservationImage(Uint8List(0)));
  }

  group('오류 분류', () {
    // Gemini 호출은 Firebase가 아니라 http 패키지로 통신한다
    test('Gemini 서버에 닿지 못하면 네트워크 오류다', () async {
      expect(
        await failWith(ClientException('Failed host lookup')),
        isA<OcrNetworkException>(),
      );
      expect(
        await failWith(const SocketException('Failed host lookup')),
        isA<OcrNetworkException>(),
      );
      // 주소는 찾았지만 보안 연결을 맺다가 끊겼다. http 패키지가 ClientException으로 감싸지 않는다
      expect(
        await failWith(const HandshakeException('Connection terminated')),
        isA<OcrNetworkException>(),
      );
    });

    // App Check는 연결이 끊겨도 코드를 unknown으로 알린다
    test('App Check 토큰을 받지 못한 이유가 연결 끊김이면 네트워크 오류다', () async {
      final error = FirebaseException(
        plugin: 'firebase_app_check',
        code: 'unknown',
      );

      isOffline = true;
      expect(await failWith(error), isA<OcrNetworkException>());

      isOffline = false;
      expect(await failWith(error), isA<OcrUnknownException>());
    });

    test('응답을 읽지 못하면 분석 실패다', () async {
      expect(
        await failWith(const FormatException('Unexpected character')),
        isA<OcrParsingException>(),
      );
    });

    test('예약 이미지가 아니라는 오류는 그대로 알린다', () async {
      expect(
        await failWith(OcrNotReservationException('예약 이미지 아님')),
        isA<OcrNotReservationException>(),
      );
    });
  });

  group('Crashlytics 기록', () {
    // Remote Config에 잘못된 모델 ID를 넣었을 때다. 이유가 서버의 메시지에만 있다
    test('서버가 거부한 이유를 남긴다', () async {
      final error = ServerException('Publisher model was not found');

      await failWith(error);

      expect(recorded.single, same(error));
    });

    test('응답 원문이 섞일 수 있는 오류는 종류만 남긴다', () async {
      for (final error in <Object>[
        const FormatException('Unexpected end of input', '{"name":"홍길동"'),
        FirebaseAISdkException('Unhandled format for Candidate: 홍길동'),
        FirebaseAIException('Candidate was blocked: 홍길동'),
      ]) {
        await failWith(error);
      }

      expect(recorded, hasLength(3));
      expect(recorded.join(), isNot(contains('홍길동')));
    });

    // 앱이나 설정을 고쳐서 풀리는 실패가 아니다
    test('서버가 잠시 과부하면 남기지 않는다', () async {
      await failWith(FirebaseAIException('Server Error [503]: overloaded'));
      await failWith(
        ServerException('Resource exhausted, please try again later.'),
      );

      expect(recorded, isEmpty);
    });

    test('할당량을 넘으면 늘려야 하므로 남긴다', () async {
      final error = QuotaExceeded('You exceeded your current quota');

      await failWith(error);

      expect(recorded.single, same(error));
    });

    test('연결이 끊겼거나 예약 이미지가 아니면 남기지 않는다', () async {
      await failWith(ClientException('Failed host lookup'));
      await failWith(OcrNotReservationException('예약 이미지 아님'));
      isOffline = true;
      await failWith(
        FirebaseException(plugin: 'firebase_app_check', code: 'unknown'),
      );

      expect(recorded, isEmpty);
    });
  });
}
