import 'package:fpdart/fpdart.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/exceptions/auth_exceptions.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

part 'consent_controller.g.dart';

/// 스크린샷 전송 동의와 사용 데이터 수집 동의의 저장·철회를 UseCase에 위임한다 (ADR-0010)
///
/// autoDispose라 저장하는 동안 구독하는 곳이 있어야 한다. 화면은 [state]를 watch하거나 listen한다.
@riverpod
class ConsentController extends _$ConsentController {
  final _logger = Logger();

  @override
  FutureOr<void> build() {}

  /// 저장했으면 true. 실패하면 [state]가 에러가 된다
  Future<bool> save(ConsentType type, {required bool isAgreed}) async {
    final isSaved = await _save(type, isAgreed: isAgreed);
    if (isSaved && ref.mounted) ref.invalidate(currentUserProvider);
    return isSaved;
  }

  /// 가입 중에 쓴다. 사용자 정보를 다시 읽지 않는다
  ///
  /// 닉네임까지 저장하고 동의 화면으로 돌아왔을 때 다시 읽으면, 가입이 끝난 것으로 보고
  /// 역할 선택을 건너뛰어 홈으로 간다. 가입을 마칠 때 어차피 다시 읽는다
  Future<bool> saveDuringSignUp(ConsentType type, {required bool isAgreed}) =>
      _save(type, isAgreed: isAgreed);

  Future<bool> _save(ConsentType type, {required bool isAgreed}) async {
    state = const AsyncLoading();

    final uid = ref.read(currentUserProvider).value?.id;
    final Either<Exception, void> result = uid == null
        ? left(AuthUserNotFoundException(message: '로그인된 사용자가 없습니다.'))
        : await ref
              .read(consentUseCaseProvider)
              .saveConsent(uid: uid, type: type, isAgreed: isAgreed);
    final stackTrace = StackTrace.current;

    return result.fold(
      (e) {
        _logger.e('동의 저장 실패', error: e);
        if (ref.mounted) state = AsyncError(e, stackTrace);
        return false;
      },
      (_) {
        if (ref.mounted) state = const AsyncData(null);
        return true;
      },
    );
  }
}
