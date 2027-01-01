import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';

/// 가입 동의 화면의 항목 하나. 꺾쇠가 아닌 곳을 누르면 체크가 바뀐다
class ConsentCheckRow extends StatelessWidget {
  const ConsentCheckRow({
    super.key,
    required this.label,
    required this.isChecked,
    required this.onChanged,
    this.detail,
  });

  final String label;
  final bool isChecked;
  final ValueChanged<bool> onChanged;

  /// 오른쪽 꺾쇠를 눌러 여는 자세한 내용. 없으면 꺾쇠가 없다.
  /// `label`은 스크린 리더가 읽는다
  final ({String label, VoidCallback onPressed})? detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: MergeSemantics(
            child: Semantics(
              checked: isChecked,
              // 정하지 않으면 iOS의 VoiceOver가 누를 수 없는 항목으로 읽는다
              enabled: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(!isChecked),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: inputFormComponentHeight,
                  ),
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: 16,
                      end: detail == null ? 12 : 0,
                    ),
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
          ),
        ),
        if (detail case final detail?)
          IconButton(
            onPressed: detail.onPressed,
            icon: Icon(
              CupertinoIcons.chevron_forward,
              size: 18,
              color: context.tertiaryLabel,
              semanticLabel: detail.label,
            ),
          ),
      ],
    );
  }
}
