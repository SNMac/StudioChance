import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/exceptions/auth_exceptions.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/action_runner.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

part 'consent_controller.g.dart';

/// 스크린샷 전송 동의와 사용 데이터 수집 동의의 저장·철회를 UseCase에 위임한다 (ADR-0010)
@riverpod
class ConsentController extends _$ConsentController with ActionRunner {
  @override
  FutureOr<void> build() {}

  /// 저장했으면 true. 실패하면 [state]가 에러가 된다
  Future<bool> save(ConsentType type, {required bool isAgreed}) => _save(
    type,
    isAgreed: isAgreed,
    onSuccess: () => ref.invalidate(currentUserProvider),
  );

  /// 가입 중에 쓴다. 사용자 정보를 다시 읽지 않는다
  ///
  /// 닉네임까지 저장하고 동의 화면으로 돌아왔을 때 다시 읽으면, 가입이 끝난 것으로 보고
  /// 역할 선택을 건너뛰어 홈으로 간다. 가입을 마칠 때 어차피 다시 읽는다
  Future<bool> saveDuringSignUp(ConsentType type, {required bool isAgreed}) =>
      _save(type, isAgreed: isAgreed);

  Future<bool> _save(
    ConsentType type, {
    required bool isAgreed,
    void Function()? onSuccess,
  }) {
    return runAction('동의 저장', () async {
      final uid = ref.read(currentUserProvider).value?.id;
      if (uid == null) {
        return left(AuthUserNotFoundException(message: '로그인된 사용자가 없습니다.'));
      }
      return ref
          .read(consentUseCaseProvider)
          .saveConsent(uid: uid, type: type, isAgreed: isAgreed);
    }, onSuccess: onSuccess);
  }
}
