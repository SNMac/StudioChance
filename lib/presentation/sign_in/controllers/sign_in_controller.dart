import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/exceptions/auth_exceptions.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/use_cases/auth_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

part 'sign_in_controller.g.dart';

@riverpod
class SignInController extends _$SignInController {
  @override
  AsyncValue<User?> build() {
    return const AsyncData(null);
  }

  Future<void> signInWithGoogle() async {
    state = const AsyncLoading();

    final useCase = ref.read(authUseCaseProvider);
    final result = await useCase.signInWithGoogle();

    _handleAuthResult(result);
  }

  Future<void> signInWithApple() async {
    state = const AsyncLoading();

    final useCase = ref.read(authUseCaseProvider);
    final result = await useCase.signInWithApple();

    _handleAuthResult(result);
  }

  void _handleAuthResult(Either<Exception, User> result) {
    result.fold(
      (exception) {
        if (exception is AuthException && exception.isSilentable) {
          state = const AsyncData(null);
        } else {
          state = AsyncError(exception, StackTrace.current);
        }
      },
      (user) {
        // 로그인은 됐는데 사용자 정보를 읽지 못했으면, 같은 계정으로 다시 로그인해도 로그인 상태가
        // 바뀌지 않아 사용자 정보를 다시 읽지 않는다. 그대로 두면 로그인 화면에 머문다
        if (ref.read(currentUserProvider).hasError) {
          ref.invalidate(currentUserProvider);
        }
        state = AsyncData(user);
      },
    );
  }
}
