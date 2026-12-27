import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:logger/logger.dart';

import 'package:studio_chance/data/data_sources/non_fatal_error_recorder.dart';

/// 사용자가 하는 저장의 트랜잭션 시도 횟수. 기본값(5회)은 재시도 간격이 늘어나
/// 오프라인이라고 알리기까지 8초쯤 걸린다
const int serverWriteMaxAttempts = 2;

/// 앱이나 배포가 잘못되지 않아도 나는 코드라 Crashlytics에 남기지 않는다. 연결이 끊기거나,
/// 다른 멤버가 먼저 지우거나, 추방·로그아웃으로 권한을 잃었을 때 온다
///
/// `unauthenticated`는 넣지 않는다. 로그인한 뒤에만 부르는 Callable에서 App Check 설정이
/// 잘못됐을 때 오는 코드다
const _expectedCodes = {
  'permission-denied',
  'not-found',
  'unavailable',
  'deadline-exceeded',
  'aborted',
  'cancelled',
};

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
  /// 실패했는지가 남는다. [expectedCodes]에 든 코드는 Crashlytics에 남기지 않는다
  Exception handleFirestoreError(
    Object e,
    StackTrace stackTrace, {
    Set<String> expectedCodes = _expectedCodes,
  }) {
    logger.e(errorLogTag, error: e, stackTrace: stackTrace);

    if (isDomainException(e)) return e as Exception;

    if (e is FirebaseException) {
      if (!expectedCodes.contains(e.code)) _recordFirebaseError(e);
      return mapFirebaseCode(e.code, e.message ?? 'Cloud Firestore Error');
    }

    // 문서를 모델로 바꾸지 못했거나 예상하지 못한 오류다. TypeError의 메시지에는 타입 이름만
    // 있지만, 나머지는 문서의 값이 섞일 수 있어 종류만 남긴다
    _record(e is TypeError ? e : RedactedError(e), stackTrace);

    // 모르는 enum 값은 ArgumentError로 온다
    if (e is TypeError || e is FormatException || e is ArgumentError) {
      return buildParsingException('데이터 파싱에 실패했습니다.\n${e.toString()}');
    }
    return mapFirebaseCode('', e.toString());
  }

  void _recordFirebaseError(FirebaseException e) {
    // 조회에 필요한 인덱스를 배포하지 않았을 때는 failed-precondition으로 오고, 인덱스를 만드는
    // 링크가 원래 메시지에 있다. 다른 코드의 메시지에는 문서 경로가 들어갈 수 있다
    final error = e.code == 'failed-precondition' ? e : RedactedError(e);
    // Crashlytics는 스택으로 이슈를 묶는다. 플러그인이 던진 오류의 스택은 어느 조회든 비슷하므로
    // 부른 자리의 스택을 쓰고, 모든 조회가 거치는 이 클래스의 프레임은 뺀다
    final callerFrames = StackTrace.current.toString().split('\n').skip(2);
    _record(error, StackTrace.fromString(callerFrames.join('\n')));
  }

  void _record(Object error, StackTrace stackTrace) =>
      unawaited(_recordNonFatalError.tryRecord(error, stackTrace, errorLogTag));
}
