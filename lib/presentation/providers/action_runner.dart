import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/utils/crash_context.dart';

/// 저장·삭제처럼 한 번에 하나만 해야 하는 액션을 실행한다.
///
/// 중복 호출은 여기서 막는다. 화면은 상태의 `isLoading`으로 처리 중 표시만 한다 —
/// 화면마다 막으면 표시를 빠뜨린 곳에서 연타한 만큼 저장된다.
mixin ActionRunner on AnyNotifier<AsyncValue<void>, void> {
  final _logger = Logger();

  /// [action]이 성공하면 true. 실패하면 false이고 이유는 상태의 [AsyncError]로 알린다.
  ///
  /// - [label]은 Crashlytics에도 남으므로 이름이나 ID를 넣지 않는다
  /// - 앞선 액션을 처리하는 중이면 아무것도 하지 않고 false를 돌려준다. 이때는 상태에 오류가 없다
  /// - 처리하는 동안 화면을 떠나도 끝까지 처리한다. 사용자 정보를 다시 읽는 것처럼 화면과
  ///   관계없이 해야 하는 일은 화면이 아니라 [onSuccess]·[onFailure]에 둔다
  Future<bool> runAction(
    String label,
    Future<Either<Exception, void>> Function() action, {
    void Function()? onSuccess,
    void Function(Exception error)? onFailure,
  }) async {
    if (state.isLoading) return false;

    // autoDispose라 구독하던 화면이 닫히면 정리되고, 그 뒤 state나 ref를 쓰면 예외가 난다
    final link = ref.keepAlive();
    final crashContext = ref.read(crashContextProvider)..actionStarted(label);
    state = const AsyncLoading();
    try {
      final result = await action();
      final stackTrace = StackTrace.current;

      return result.fold<bool>(
        (e) {
          _logger.e('$label 실패', error: e);
          crashContext.actionFailed(label, e);
          state = AsyncError(e, stackTrace);
          onFailure?.call(e);
          return false;
        },
        (_) {
          crashContext.actionSucceeded(label);
          state = const AsyncData(null);
          onSuccess?.call();
          return true;
        },
      );
    } catch (e, stackTrace) {
      // Either에 담기지 않은 예외는 예상하지 못한 오류다. 로딩에 멈추면 다시 시도할 수 없어
      // 오류로 끝내되, 붙잡지 않았을 때처럼 Crashlytics에 남도록 넘긴다 (bootstrap.dart)
      _logger.e('$label 실패', error: e);
      crashContext.actionFailed(label, e);
      state = AsyncError(e, stackTrace);
      Zone.current.handleUncaughtError(e, stackTrace);
      return false;
    } finally {
      link.close();
    }
  }
}
