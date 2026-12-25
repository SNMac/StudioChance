import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/domain/use_cases/auth_use_case_provider.dart';

part 'sign_out_controller.g.dart';

/// 로그아웃 액션을 UseCase에 위임한다.
/// (CLAUDE.md "Presentation → Domain 접근 규칙")
@riverpod
class SignOutController extends _$SignOutController {
  final _logger = Logger();

  @override
  FutureOr<void> build() {}

  /// 기기 등록 해제를 먼저 기다리므로 네트워크가 느리면 오래 걸린다. 그동안 [state]는
  /// [AsyncLoading]이고 계정 화면이 로딩을 보여준다
  Future<void> signOut() async {
    state = const AsyncLoading();
    try {
      await ref.read(authUseCaseProvider).signOut();
      // 로그아웃하면 로그인 화면으로 넘어가 이 Provider가 먼저 정리될 수 있다
      if (ref.mounted) state = const AsyncData(null);
    } catch (e, stackTrace) {
      _logger.e('로그아웃 실패', error: e);
      if (ref.mounted) state = AsyncError(e, stackTrace);
    }
  }
}
