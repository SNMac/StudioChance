import 'package:fpdart/fpdart.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/domain/use_cases/auth_use_case_provider.dart';

part 'social_account_controller.g.dart';

/// 현재 계정에 연동된 소셜 계정(로그인 방법)
///
/// 스트림이 아니라 한 번 읽는 값이다. firebase_auth는 연동 직후 `userChanges()` 이벤트를
/// 보내지 않으므로, [SocialAccountController]가 연동·해제를 마치면 다시 읽게 한다.
/// Firestore의 `authProviders`는 로그인할 때만 갱신되어 쓰지 않는다
@riverpod
List<SocialProvider> linkedProviders(Ref ref) =>
    ref.watch(authUseCaseProvider).getLinkedProviders();

/// 소셜 계정 연동·해제를 UseCase에 위임한다. (CLAUDE.md "Presentation → Domain 접근 규칙")
///
/// 성공하면 true를 돌려준다. 실패는 [state]의 [AsyncError]를 마이페이지가 듣고 알린다.
@riverpod
class SocialAccountController extends _$SocialAccountController {
  final _logger = Logger();

  @override
  FutureOr<void> build() {}

  Future<bool> link(SocialProvider provider) => _run(
    '소셜 계정 연동',
    () => ref.read(authUseCaseProvider).linkProvider(provider),
  );

  Future<bool> unlink(SocialProvider provider) => _run(
    '소셜 계정 연동 해제',
    () => ref.read(authUseCaseProvider).unlinkProvider(provider),
  );

  Future<bool> _run(
    String label,
    Future<Either<Exception, void>> Function() action,
  ) async {
    state = const AsyncLoading();

    final result = await action();
    final stackTrace = StackTrace.current;
    // 실패해도 다시 읽는다. 해제는 서버의 최신 상태를 받은 뒤에 실패할 수 있다
    ref.invalidate(linkedProvidersProvider);

    return result.fold(
      (e) {
        _logger.e('$label 실패', error: e);
        state = AsyncError(e, stackTrace);
        return false;
      },
      (_) {
        state = const AsyncData(null);
        return true;
      },
    );
  }
}
