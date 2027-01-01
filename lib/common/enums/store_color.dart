import 'package:json_annotation/json_annotation.dart';

@JsonEnum(valueField: 'jsonValue')
enum StoreColor {
  red('RED'),
  orange('ORANGE'),
  yellow('YELLOW'),
  green('GREEN'),
  blue('BLUE'),
  indigo('INDIGO'),
  purple('PURPLE');

  /// Firestore에 저장하는 값
  final String jsonValue;

  const StoreColor(this.jsonValue);

  String get displayName => switch (this) {
    StoreColor.red => '빨간색',
    StoreColor.orange => '주황색',
    StoreColor.yellow => '노란색',
    StoreColor.green => '초록색',
    StoreColor.blue => '파란색',
    StoreColor.indigo => '남색',
    StoreColor.purple => '보라색',
  };
}
