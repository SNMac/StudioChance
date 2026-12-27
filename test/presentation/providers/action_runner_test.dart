import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/common/utils/crash_context.dart';
import 'package:studio_chance/presentation/providers/action_runner.dart';

import '../../helpers/fake_crash_context.dart';

class _TestController extends AsyncNotifier<void> with ActionRunner {
  static bool isDisposed = false;

  @override
  FutureOr<void> build() {
    isDisposed = false;
    ref.onDispose(() => isDisposed = true);
  }
}

final _provider = AsyncNotifierProvider.autoDispose<_TestController, void>(
  _TestController.new,
);

void main() {
  late ProviderContainer container;
  late FakeCrashContext crashContext;

  setUp(() {
    crashContext = FakeCrashContext();
    container = ProviderContainer(
      overrides: [crashContextProvider.overrideWithValue(crashContext)],
    );
    addTearDown(container.dispose);
  });

  _TestController controller() => container.read(_provider.notifier);

  test('처리하는 동안 다시 부르면 실행하지 않고, 앞선 액션의 상태를 바꾸지 않는다', () async {
    final states = <AsyncValue<void>>[];
    container.listen(_provider, (_, next) => states.add(next));
    final pending = Completer<Either<Exception, void>>();
    var runCount = 0;
    Future<Either<Exception, void>> action() {
      runCount++;
      return pending.future;
    }

    final first = controller().runAction('저장', action);
    expect(await controller().runAction('저장', action), isFalse);
    expect(container.read(_provider).isLoading, isTrue);
    pending.complete(right(null));

    expect(await first, isTrue);
    expect(runCount, 1);
    expect(states.where((s) => s.hasError), isEmpty);
    expect(await controller().runAction('저장', () async => right(null)), isTrue);
  });

  test('구독하던 화면이 닫혀도 끝까지 처리하고, 끝나면 정리된다', () async {
    final screen = container.listen(_provider, (_, _) {});
    final pending = Completer<Either<Exception, void>>();
    var succeeded = false;
    final result = controller().runAction(
      '저장',
      () => pending.future,
      onSuccess: () => succeeded = true,
    );

    screen.close();
    await container.pump();
    expect(_TestController.isDisposed, isFalse);
    pending.complete(right(null));

    expect(await result, isTrue);
    expect(succeeded, isTrue);
    await container.pump();
    expect(_TestController.isDisposed, isTrue);
  });

  test('실패하면 오류를 한 번 알리고 onFailure만 부른다', () async {
    final error = Exception('오프라인');
    final failures = <Exception>[];
    container.listen(_provider, (_, _) {});

    final result = await controller().runAction(
      '저장',
      () async => left(error),
      onSuccess: () => fail('실패했는데 onSuccess를 불렀다'),
      onFailure: failures.add,
    );

    expect(result, isFalse);
    expect(container.read(_provider).error, error);
    expect(failures, [error]);
  });

  // 화면은 whenOrNull(error:)로 다이얼로그를 띄운다
  test('실패한 뒤 다시 시도하는 동안 지난 오류를 또 알리지 않는다', () async {
    var alertCount = 0;
    container.listen(
      _provider,
      (_, next) => next.whenOrNull(error: (_, _) => alertCount++),
    );
    await controller().runAction('저장', () async => left(Exception('오프라인')));

    await controller().runAction('저장', () async => right(null));

    expect(alertCount, 1);
  });

  // 처리되지 않은 오류로 넘겨야 bootstrap.dart가 Crashlytics에 보낸다
  test('Either에 담기지 않은 예외는 처리되지 않은 오류로도 넘기고, 다시 시도할 수 있다', () async {
    container.listen(_provider, (_, _) {});
    final error = StateError('예상하지 못한 오류');
    final uncaught = <Object>[];

    final result = await runZonedGuarded(
      () => controller().runAction('저장', () async => throw error),
      (e, _) => uncaught.add(e),
    );

    expect(result, isFalse);
    expect(container.read(_provider).error, error);
    expect(uncaught, [error]);
    expect(await controller().runAction('저장', () async => right(null)), isTrue);
  });

  group('Crashlytics 기록', () {
    test('시작과 결과를 남긴다', () async {
      container.listen(_provider, (_, _) {});

      await controller().runAction('저장', () async => right(null));

      expect(crashContext.keys['last_action'], '저장');
      expect(crashContext.logs, ['저장 시작', '저장 완료']);
    });

    // 오류 메시지에는 문서 경로나 입력한 값이 섞일 수 있다
    test('실패는 종류와 코드만 남긴다', () async {
      container.listen(_provider, (_, _) {});

      await controller().runAction(
        '저장',
        () async => left(
          StorePermissionDeniedException(
            message: 'stores/store-1',
            code: 'permission-denied',
          ),
        ),
      );

      expect(
        crashContext.logs.last,
        '저장 실패: StorePermissionDeniedException (permission-denied)',
      );
    });
  });
}
