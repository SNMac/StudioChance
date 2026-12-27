import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:logger/logger.dart';

import 'package:studio_chance/data/data_sources/non_fatal_error_recorder.dart';

/// 사용자가 하는 저장의 트랜잭션 시도 횟수. 기본값(5회)은 재시도 간격이 늘어나
/// 오프라인이라고 알리기까지 8초쯤 걸린다
const int serverWriteMaxAttempts = 2;

/// Firestore DataSource 공통 에러 핸들링 기반 클래스
///
/// - Firebase 에러 코드 추출 / 파싱 예외 감지 / 도메인 예외 통과 로직을 단일 위치에 구현
/// - 서브클래스는 [errorLogTag], [isDomainException], [buildParsingException],
///   [mapFirebaseCode] 네 멤버를 구현하여 도메인별 Exception을 제공한다
abstract class FirestoreDataSourceBase {
  // 서브클래스에서도 직접 사용 가능 (Dart에 protected 없음)
  final Logger logger = Logger();

  final NonFatalErrorRecorder _recordNonFatalError;

  FirestoreDataSourceBase({
    this._recordNonFatalError = recordNonFatalErrorToCrashlytics,
  });

  /// 로그 태그 (예: 'Reservation Firestore Error')
  String get errorLogTag;

  /// [e]가 이미 도메인 예외인지 여부 (예: `e is ReservationException`)
  bool isDomainException(Object e);

  /// 문서를 모델로 바꾸지 못했을 때 반환할 파싱 예외
  Exception buildParsingException(String message);

  /// Firebase 에러 코드 → 도메인 예외 매핑
  ///
  /// [code]: FirebaseException.code, 또는 비-Firebase 예외의 경우 `''`
  Exception mapFirebaseCode(String code, String message);

  /// 서버에 닿을 때만 쓴다. 오프라인이면 아무것도 저장하지 않고 `unavailable`로 실패한다
  ///
  /// 오프라인에서는 조회만 할 수 있으므로 사용자가 저장·수정·삭제하는 쓰기는 모두 이것(읽기도
  /// 필요하면 `runTransaction`)으로 한다. `set`·`update`·`delete`와 `WriteBatch`는 오프라인에서
  /// 실패하지 않고 기기에 쌓여, 화면에는 저장된 것처럼 보이다가 연결되면 뒤늦게 전송된다.
  Future<void> writeToServer(
    FirebaseFirestore firestore,
    void Function(Transaction tx) write,
  ) => firestore.runTransaction(
    (tx) async => write(tx),
    maxAttempts: serverWriteMaxAttempts,
  );

  /// [stackTrace]는 오류를 잡은 자리의 것을 넘긴다. 파싱 오류는 스택에만 어느 필드에서
  /// 실패했는지가 남는다
  Exception handleFirestoreError(Object e, StackTrace stackTrace) {
    logger.e(errorLogTag, error: e, stackTrace: stackTrace);

    if (isDomainException(e)) return e as Exception;

    // 모르는 enum 값은 ArgumentError로 온다
    if (e is TypeError || e is FormatException || e is ArgumentError) {
      return buildParsingException('데이터 파싱에 실패했습니다.\n${e.toString()}');
    }

    if (e is FirebaseException) {
      if (e.code == 'failed-precondition') {
        // 조회에 필요한 인덱스를 배포하지 않았을 때의 코드다. 안내 창으로 끝나 사용자 기기 밖에서는
        // 알 수 없으므로 남긴다. 인덱스를 만드는 링크는 원래 오류의 메시지에 있다.
        // Crashlytics는 스택으로 이슈를 묶으므로, 모든 조회가 거치는 이 메서드의 프레임은 뺀다
        final callerFrames = StackTrace.current.toString().split('\n').skip(1);
        unawaited(
          _recordNonFatalError.tryRecord(
            e,
            StackTrace.fromString(callerFrames.join('\n')),
            errorLogTag,
          ),
        );
      }
      return mapFirebaseCode(e.code, e.message ?? 'Cloud Firestore Error');
    }

    return mapFirebaseCode('', e.toString());
  }
}
