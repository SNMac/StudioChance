import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:logger/logger.dart';

import 'package:studio_chance/common/utils/exception_utils.dart';

/// 앱을 멈추지 않는 오류를 Crashlytics에 남긴다 (테스트에서 바꿔 끼우기 위해 주입)
///
/// 무엇을 남기고 무엇을 남기지 않는지는 CLAUDE.md의 "로그와 Crashlytics"를 따른다
typedef NonFatalErrorRecorder = Future<void> Function(
  Object error,
  StackTrace stackTrace,
  String reason,
);

Future<void> recordNonFatalErrorToCrashlytics(
  Object error,
  StackTrace stackTrace,
  String reason,
) => _recordOnce(error, stackTrace, reason);

final NonFatalErrorRecorder _recordOnce = recordingOncePerError(
  (error, stackTrace, reason) => FirebaseCrashlytics.instance.recordError(
    error,
    stackTrace,
    reason: reason,
  ),
);

/// 같은 오류는 앱을 켠 동안 한 번만 [record]로 넘긴다
///
/// Crashlytics는 비치명 오류를 최근 8건만 보관한다. 실시간 조회나 자동 재시도에서 되풀이되는
/// 오류 하나가 다른 오류를 밀어내지 않게 한다. 파싱 오류는 필드가 달라도 메시지가 같으므로
/// 스택의 앞부분까지 비교한다
NonFatalErrorRecorder recordingOncePerError(NonFatalErrorRecorder record) {
  final recorded = <String>{};
  return (error, stackTrace, reason) async {
    final topFrames = stackTrace.toString().split('\n').take(3).join('\n');
    if (!recorded.add('$reason\n$error\n$topFrames')) return;
    await record(error, stackTrace, reason);
  };
}

/// 종류와 코드만 남긴 오류. 원래 메시지에 문서나 응답의 원문이 섞일 수 있을 때 대신 남긴다
/// (ADR-0010)
class RedactedError implements Exception {
  final String _code;

  RedactedError(Object error) : _code = errorCodeOf(error);

  @override
  String toString() => _code;
}

extension SafeNonFatalErrorRecorder on NonFatalErrorRecorder {
  /// 기록이 실패해도 예외를 밖으로 내보내지 않는다. 기록은 부가 작업이라
  /// 이 실패가 원래 하던 일의 결과를 깨면 안 된다
  Future<void> tryRecord(
    Object error,
    StackTrace stackTrace,
    String reason,
  ) async {
    try {
      await this(error, stackTrace, reason);
    } catch (recordError) {
      Logger().w('Crashlytics 기록 실패', error: recordError);
    }
  }
}
