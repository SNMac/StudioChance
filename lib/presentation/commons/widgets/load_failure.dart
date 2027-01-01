import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/widgets/app_text.dart';

/// 화면에 보여줄 것을 불러오지 못했을 때의 안내와 '다시 시도' 버튼
class LoadFailure extends StatelessWidget {
  const LoadFailure({super.key, required this.title, required this.onRetry});

  final String title;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        AppText(title, style: textTheme.bodyLarge, textAlign: TextAlign.center),
        Text(
          '잠시 후 다시 시도해 주세요.',
          style: textTheme.labelLarge?.copyWith(color: context.secondaryLabel),
        ),
        CupertinoButton(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: horizontalPadding,
          ),
          onPressed: onRetry,
          child: Text(
            '다시 시도',
            style: textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}
