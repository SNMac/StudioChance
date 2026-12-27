import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:fpdart/fpdart.dart';
import 'package:http/http.dart' show ClientException;
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:studio_chance/common/exceptions/ocr_exceptions.dart';
import 'package:studio_chance/data/data_sources/gemini_data_source.dart';
import 'package:studio_chance/data/data_sources/non_fatal_error_recorder.dart';
import 'package:studio_chance/data/data_sources/offline_checker.dart';
import 'package:studio_chance/domain/entities/reservation_ocr_result.dart';
import 'package:studio_chance/domain/repository_interfaces/reservation_ocr_repository.dart';

part 'reservation_ocr_repository_impl.g.dart';

class ReservationOcrRepositoryImpl implements ReservationOcrRepository {
  final Logger _logger = Logger();
  final GeminiDataSource _geminiDataSource;
  final OfflineChecker _isOffline;
  final NonFatalErrorRecorder _recordNonFatalError;

  ReservationOcrRepositoryImpl({
    required this._geminiDataSource,
    this._isOffline = isDeviceOffline,
    this._recordNonFatalError = recordNonFatalErrorToCrashlytics,
  });

  @override
  Future<Either<Exception, ReservationOcrResult>> analyzeReservationImage(
    Uint8List imageBytes, {
    Map<String, List<String>>? storeSpaceMap,
  }) async {
    try {
      final model = await _geminiDataSource.analyzeReservationImage(
        imageBytes,
        storeSpaceMap: storeSpaceMap,
      );
      return right(model.toEntity());
    } catch (e, stackTrace) {
      _logger.e('OCR 분석 실패', error: e, stackTrace: stackTrace);
      final exception = await _toOcrException(e);
      // 앱이 던진 OcrException은 이미지에서 예약을 찾지 못한 것이라 남기지 않는다
      if (e is! OcrException &&
          exception is! OcrNetworkException &&
          !_isServerOverloaded(e)) {
        unawaited(
          _recordNonFatalError.tryRecord(
            _recordableError(e),
            stackTrace,
            '스크린샷 자동 입력 실패',
          ),
        );
      }
      return left(exception);
    }
  }

  /// 잠시 뒤 다시 하면 되는 서버 과부하(5xx, 429). firebase_ai가 상태 코드를 따로 알려 주지 않아
  /// 메시지로 가린다. 할당량을 넘은 429는 [QuotaExceeded]로 오고, 늘려야 풀리므로 남긴다
  bool _isServerOverloaded(Object e) =>
      e is FirebaseAIException &&
      (e.message.startsWith('Server Error [5') ||
          e.message.startsWith('Resource exhausted'));

  /// 모델 ID나 App Check 설정이 잘못되면 서버가 이유를 메시지로 알려 준다. 그 밖의 오류는
  /// 메시지에 Gemini 응답(예약자 이름·연락처)이 섞일 수 있어 종류만 남긴다
  Object _recordableError(Object e) => switch (e) {
    ServerException() ||
    ServiceApiNotEnabled() ||
    InvalidApiKey() ||
    QuotaExceeded() ||
    UnsupportedUserLocation() ||
    FirebaseException() ||
    TypeError() => e,
    _ => RedactedError(e),
  };

  Future<OcrException> _toOcrException(Object e) async => switch (e) {
    OcrException() => e,
    FormatException() || TypeError() => OcrParsingException(e.toString()),
    // firebase_ai는 http 패키지로 통신해, 연결이 끊기면 FirebaseException이 아니라 이 오류가 난다
    // 보안 연결을 맺다가 끊긴 오류(TlsException)는 http 패키지가 감싸지 않는다
    ClientException() ||
    SocketException() ||
    TlsException() ||
    TimeoutException() => OcrNetworkException(e.toString()),
    FirebaseException(
      code: final code &&
          ('unavailable' || 'deadline-exceeded' || 'network-request-failed'),
    ) =>
      OcrNetworkException(e.toString(), code: code),
    _ when await _isOffline() => OcrNetworkException(e.toString()),
    _ => OcrUnknownException(e.toString()),
  };
}

@Riverpod(keepAlive: true)
ReservationOcrRepository reservationOcrRepository(Ref ref) {
  return ReservationOcrRepositoryImpl(
    geminiDataSource: ref.watch(geminiDataSourceProvider),
  );
}
