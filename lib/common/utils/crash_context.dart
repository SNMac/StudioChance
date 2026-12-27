import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/utils/exception_utils.dart';

part 'crash_context.g.dart';

/// 오류가 나기 직전에 무엇을 하고 있었는지 Crashlytics 기록에 함께 싣는다
///
/// Crashlytics가 스스로 남기는 화면 이동 기록은 Google Analytics를 켰을 때만 쌓이는데, 이 앱은
/// 사용 데이터 수집에 동의한 사용자에게만 켠다. 이름·연락처·uid·문서 ID는 넣지 않는다 (ADR-0010)
abstract interface class CrashContext {
  /// 시간순으로 쌓이는 한 줄
  void log(String message);

  /// 마지막 값만 남는 상태
  void setKey(String key, String value);
}

/// 실제 구현은 Firebase를 초기화하는 bootstrap.dart가 넣는다. 테스트에서는 아무것도 하지 않는다
@Riverpod(keepAlive: true)
CrashContext crashContext(Ref ref) => const _NoCrashContext();

class _NoCrashContext implements CrashContext {
  const _NoCrashContext();

  @override
  void log(String message) {}

  @override
  void setKey(String key, String value) {}
}

extension ActionCrashContext on CrashContext {
  void actionStarted(String label) {
    setKey('last_action', label);
    log('$label 시작');
  }

  void actionSucceeded(String label) => log('$label 완료');

  void actionFailed(String label, Object error) =>
      log('$label 실패: ${errorCodeOf(error)}');
}
