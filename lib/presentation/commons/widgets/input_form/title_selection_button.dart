import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';

class TitleSelectionButton<T> extends StatelessWidget {
  final T value;
  final String title;

  /// 제목 아래에 표시할 설명. 있으면 행이 내용만큼 높아진다
  final String? description;
  final bool isSelected;
  final VoidCallback? onPressed;
  final Widget? leading;

  const TitleSelectionButton({
    super.key,
    required this.value,
    required this.title,
    this.description,
    required this.isSelected,
    required this.onPressed,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      height: description == null ? inputFormComponentHeight : null,
      child: CupertinoButton(
        padding: EdgeInsetsDirectional.zero,
        onPressed: onPressed,
        borderRadius: BorderRadius.zero,
        child: Container(
          padding: EdgeInsetsDirectional.symmetric(
            horizontal: horizontalPadding,
            vertical: description == null ? 0 : 10,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: 8,
            children: [
              ?leading,
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.normal,
                        color: onPressed != null
                            ? context.label
                            : context.tertiaryLabel,
                      ),
                    ),
                    if (description != null)
                      Text(
                        description!,
                        style: textTheme.labelMedium?.copyWith(
                          color: context.secondaryLabel,
                        ),
                      ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(
                  CupertinoIcons.checkmark,
                  fontWeight: FontWeight.w600,
                  size: 16,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
