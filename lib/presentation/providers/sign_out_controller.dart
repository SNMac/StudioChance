import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/domain/use_cases/auth_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/action_runner.dart';

part 'sign_out_controller.g.dart';

/// 로그아웃 액션을 UseCase에 위임한다.
/// (CLAUDE.md "Presentation → Domain 접근 규칙")
@riverpod
class SignOutController extends _$SignOutController with ActionRunner {
  @override
  FutureOr<void> build() {}

  /// 기기 등록 해제를 먼저 기다리므로 네트워크가 느리면 오래 걸린다. 그동안 [state]는
  /// [AsyncLoading]이고 화면이 로딩을 보여준다
  Future<bool> signOut() => runAction('로그아웃', () async {
    try {
      await ref.read(authUseCaseProvider).signOut();
      return right(null);
    } on Exception catch (e) {
      return left(e);
    }
  });
}
