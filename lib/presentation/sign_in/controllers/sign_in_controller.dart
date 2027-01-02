import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/exceptions/auth_exceptions.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/use_cases/auth_use_case.dart';
import 'package:studio_chance/domain/use_cases/auth_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

part 'sign_in_controller.g.dart';

@riverpod
class SignInController extends _$SignInController {
  @override
  AsyncValue<User?> build() {
    return const AsyncData(null);
  }

  Future<void> signInWithGoogle() {
    return _signIn((useCase) => useCase.signInWithGoogle());
  }

  Future<void> signInWithApple() {
    return _signIn((useCase) => useCase.signInWithApple());
  }

  Future<void> _signIn(
    Future<Either<Exception, User>> Function(AuthUseCase useCase) request,
  ) async {
    // autoDispose라 요청하는 동안 화면이 닫히면 정리되고, 그 뒤 state나 ref를 쓰면 예외가 난다
    final link = ref.keepAlive();
    try {
      state = const AsyncLoading();
      _handleAuthResult(await request(ref.read(authUseCaseProvider)));
    } finally {
      link.close();
    }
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
