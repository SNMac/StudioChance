import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';

/// 행 오른쪽 끝에 두는 글자 버튼 (예: 신청 취소, 연결하기, 해제).
///
/// [onPressed]가 null이면 회색으로 바뀌고 눌리지 않는다.
class RowTextButton extends StatelessWidget {
  const RowTextButton({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      onPressed: onPressed,
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: onPressed == null
              ? context.tertiaryLabel
              : Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
