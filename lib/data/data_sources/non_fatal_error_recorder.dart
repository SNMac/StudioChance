import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:logger/logger.dart';

/// 앱을 멈추지 않는 오류를 Crashlytics에 남긴다 (테스트에서 바꿔 끼우기 위해 주입)
typedef NonFatalErrorRecorder = Future<void> Function(
  Object error,
  StackTrace stackTrace,
  String reason,
);

Future<void> recordNonFatalErrorToCrashlytics(
  Object error,
  StackTrace stackTrace,
  String reason,
) =>
    FirebaseCrashlytics.instance.recordError(error, stackTrace, reason: reason);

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
