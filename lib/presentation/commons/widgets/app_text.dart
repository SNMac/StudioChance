import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/extensions/string_extension.dart';

/// 한글이 단어 중간에서 줄바꿈되지 않는 [Text]. 두 줄 이상이 될 수 있는 앱의 문구에 쓴다.
///
/// 메모와 입금·확정 안내문처럼 사용자가 쓰거나 복사해 보내는 글에는 쓰지 않는다.
///
/// [data]에는 원문을 그대로 두고 그릴 때만 [StringExtension.toZwjSpan]을 적용하므로,
/// 테스트의 `find.text`와 스크린 리더는 원문을 본다
class AppText extends Text {
  const AppText(super.data, {super.key, super.style, super.textAlign});

  /// 안쪽에 [Text] 위젯이 하나 더 생기면 `find.text`가 둘을 찾을 수 있어 build를 직접 부른다
  @override
  Widget build(BuildContext context) => Text.rich(
    data!.toZwjSpan(),
    style: style,
    textAlign: textAlign,
    semanticsLabel: data,
  ).build(context);
}
