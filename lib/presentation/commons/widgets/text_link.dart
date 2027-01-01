import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 설명 글과 같은 크기의 글자 링크 (예: 개인정보 처리방침)
class TextLink extends StatelessWidget {
  const TextLink({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
    this.verticalPadding = 12,
    this.isUnderlined = false,
  });

  final String label;
  final VoidCallback onPressed;

  /// 없으면 강조색
  final Color? color;

  /// 누를 수 있는 영역에 들어가는 위아래 여백
  final double verticalPadding;

  final bool isUnderlined;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? Theme.of(context).colorScheme.primary;

    return CupertinoButton(
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: 8,
        vertical: verticalPadding,
      ),
      minimumSize: Size.zero,
      onPressed: onPressed,
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: color,
          decoration: isUnderlined ? TextDecoration.underline : null,
          decorationColor: color,
        ),
      ),
    );
  }
}
