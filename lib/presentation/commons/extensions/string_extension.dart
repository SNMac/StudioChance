import 'package:material_ui/material_ui.dart';

final RegExp _hangulPattern = RegExp(r'\p{Script=Hangul}', unicode: true);

/// '확인해 주세요'처럼 한글 뒤에 오는 '주세요' 앞의 공백
final RegExp _spaceBeforeRequestPattern = RegExp(
  r'(?<=\p{Script=Hangul}) (?=주세요)',
  unicode: true,
);

extension StringExtension on String {
  /// 한글이 단어 중간에서 줄바꿈되지 않게 한글과 붙어 있는 글자 사이에 ZWJ를 넣은 [TextSpan]
  ///
  /// 영문·주소·오류 코드는 원래 단어나 기호에서 줄이 바뀌므로 그대로 둔다. ZWJ를 넣으면
  /// 오히려 단어 중간에서 끊긴다. 이모지는 여러 코드로 이루어지기도 해서 쪼개지지 않게
  /// 눈에 보이는 글자 단위로 다룬다
  ///
  /// '주세요.'만 다음 줄에 남지 않게 그 앞의 공백은 줄바꿈 없는 공백(U+00A0)으로 바꾼다
  ///
  /// 자간은 ZWJ에도 붙어 한글 사이만 두 배로 벌어지므로, ZWJ를 자간이 없는 조각으로 나눈다
  TextSpan toZwjSpan({TextStyle? style}) => TextSpan(
    style: style,
    children: [
      for (final (index, piece) in _zwjPieces().indexed) ...[
        if (index > 0)
          const TextSpan(text: '\u200D', style: TextStyle(letterSpacing: 0)),
        TextSpan(text: piece),
      ],
    ],
  );

  /// ZWJ를 넣을 자리에서 나눈 조각
  List<String> _zwjPieces() {
    final pieces = <String>[];
    final buffer = StringBuffer();
    String? previous;
    final text = replaceAll(_spaceBeforeRequestPattern, '\u00A0');
    for (final current in text.characters) {
      if (previous != null && _shouldJoin(previous, current)) {
        pieces.add(buffer.toString());
        buffer.clear();
      }
      buffer.write(current);
      previous = current;
    }
    return pieces..add(buffer.toString());
  }

  static bool _shouldJoin(String previous, String current) {
    if (previous.trim().isEmpty || current.trim().isEmpty) return false;
    return _hangulPattern.hasMatch(previous) ||
        _hangulPattern.hasMatch(current);
  }

  /// 목적격 조사(을/를)를 붙인다. 끝 글자가 한글이 아니면(숫자·영문 등) 받침을
  /// 알 수 없으므로 '을(를)'을 붙인다
  String withObjectParticle() {
    if (isEmpty) return this;
    final last = codeUnitAt(length - 1);
    const hangulStart = 0xAC00;
    const hangulEnd = 0xD7A3;
    if (last < hangulStart || last > hangulEnd) return '$this을(를)';
    final hasFinalConsonant = (last - hangulStart) % 28 != 0;
    return hasFinalConsonant ? '$this을' : '$this를';
  }
}
