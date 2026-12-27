import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';

/// 가입 동의 화면의 항목 하나. 행 어디를 눌러도 체크가 바뀐다
class ConsentCheckRow extends StatelessWidget {
  const ConsentCheckRow({
    super.key,
    required this.label,
    required this.isChecked,
    required this.onChanged,
  });

  final String label;
  final bool isChecked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        checked: isChecked,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(!isChecked),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: inputFormComponentHeight,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 16, end: 12),
              child: Row(
                spacing: 8,
                children: [
                  Icon(
                    isChecked
                        ? CupertinoIcons.checkmark_circle_fill
                        : CupertinoIcons.circle,
                    size: 24,
                    color: isChecked
                        ? Theme.of(context).colorScheme.primary
                        : context.tertiaryLabel,
                  ),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(color: context.label),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
