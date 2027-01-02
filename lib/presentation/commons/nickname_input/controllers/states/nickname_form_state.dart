import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:studio_chance/constants/data_constants.dart';

part 'nickname_form_state.freezed.dart';

@freezed
abstract class NicknameFormState with _$NicknameFormState {
  const NicknameFormState._();

  const factory NicknameFormState({@Default('') String nickname}) =
      _NicknameFormState;

  /// 길이와 문자 규칙이 firestore.rules의 `isValidNickname()`과 같아야 한다
  /// (계약 테스트 `functions/src/contract/shared_constants.test.ts`가 검사한다).
  bool get isValid {
    final text = nickname.trim();
    if (text.isEmpty) return false;
    if (text.length > maxNicknameCharCount) return false;
    // 한글, 영문, 숫자만 허용 (자음/모음 단독 불가: ㄱ-ㅎ, ㅏ-ㅣ 제외)
    final regExp = RegExp(r'^[a-zA-Z0-9가-힣]+$');
    return regExp.hasMatch(text);
  }
}
