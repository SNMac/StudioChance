import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:fpdart/fpdart.dart';
import 'package:http/http.dart' show ClientException;
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:studio_chance/common/exceptions/ocr_exceptions.dart';
import 'package:studio_chance/data/data_sources/gemini_data_source.dart';
import 'package:studio_chance/data/data_sources/offline_checker.dart';
import 'package:studio_chance/domain/entities/reservation_ocr_result.dart';
import 'package:studio_chance/domain/repository_interfaces/reservation_ocr_repository.dart';

part 'reservation_ocr_repository_impl.g.dart';

class ReservationOcrRepositoryImpl implements ReservationOcrRepository {
  final Logger _logger = Logger();
  final GeminiDataSource _geminiDataSource;
  final OfflineChecker _isOffline;

  ReservationOcrRepositoryImpl({
    required this._geminiDataSource,
    this._isOffline = isDeviceOffline,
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
    } catch (e) {
      _logger.e('OCR 분석 실패', error: e);
      return left(await _toOcrException(e));
    }
  }

  Future<OcrException> _toOcrException(Object e) async => switch (e) {
    OcrException() => e,
    FormatException() || TypeError() => OcrParsingException(e.toString()),
    // firebase_ai는 http 패키지로 통신해, 연결이 끊기면 FirebaseException이 아니라 이 오류가 난다
    ClientException() ||
    SocketException() ||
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
