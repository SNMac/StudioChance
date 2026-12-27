import 'dart:io';
import 'dart:typed_data';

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
  late ReservationOcrRepositoryImpl repository;

  setUpAll(() => registerFallbackValue(Uint8List(0)));

  setUp(() {
    gemini = MockGeminiDataSource();
    isOffline = false;
    repository = ReservationOcrRepositoryImpl(
      geminiDataSource: gemini,
      isOffline: () async => isOffline,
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
}
