import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';

/// 전체 화면 아래에 붙는 취소·확인 버튼
class ConfirmBar extends StatelessWidget {
  const ConfirmBar({
    super.key,
    this.cancelLabel = '취소',
    this.confirmLabel = '확인',
    required this.onCancel,
    required this.onConfirm,
  });

  final String cancelLabel;
  final String confirmLabel;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      color: context.systemBackground,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: onCancel,
                  style: TextButton.styleFrom(
                    backgroundColor: context.secondarySystemFill,
                    foregroundColor: context.label,
                    textStyle: textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.normal,
                    ),
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: Text(cancelLabel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextButton(
                  onPressed: onConfirm,
                  style: TextButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    textStyle: textTheme.bodyLarge,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: Text(confirmLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
