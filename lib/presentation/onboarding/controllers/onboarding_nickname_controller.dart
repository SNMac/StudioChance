import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/domain/use_cases/user_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/action_runner.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

part 'onboarding_nickname_controller.g.dart';

@riverpod
class OnboardingNicknameController extends _$OnboardingNicknameController
    with ActionRunner {
  @override
  FutureOr<void> build() {}

  /// 닉네임을 원격 DB에 저장
  ///
  /// [refreshCurrentUser]: 저장한 뒤 사용자 정보를 다시 읽는다. 가입 중에는 끈다 —
  /// 다시 읽으면 가입이 끝난 것으로 보고 역할 선택을 건너뛰어 홈으로 간다
  Future<bool> saveNicknameToRemote(
    String nickname, {
    bool refreshCurrentUser = false,
  }) {
    return runAction(
      '닉네임 저장',
      () async {
        if (nickname.trim().isEmpty) {
          return left(UserValidationException(message: '닉네임이 입력되지 않았습니다.'));
        }

        final userUseCase = ref.read(userUseCaseProvider);
        return TaskEither(userUseCase.getCurrentUser)
            .flatMap(
              (user) => TaskEither<Exception, void>(
                () async => user == null
                    ? left(UserNotFoundException(message: '로그인 정보를 찾을 수 없습니다.'))
                    : await userUseCase.updateUser(
                        uid: user.id,
                        nickname: nickname,
                      ),
              ),
            )
            .run();
      },
      onSuccess: () {
        if (refreshCurrentUser) ref.invalidate(currentUserProvider);
      },
    );
  }
}
