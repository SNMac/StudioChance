import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/text_action_button.dart';

class DeleteCopyAddButtonRow extends StatelessWidget {
  final bool showDelete;
  final bool showCopy;
  final bool showAdd;
  final VoidCallback? onPressedDelete;
  final VoidCallback? onPressedCopy;
  final VoidCallback? onPressedAdd;

  const DeleteCopyAddButtonRow({
    super.key,
    this.showDelete = true,
    this.showCopy = true,
    this.showAdd = true,
    this.onPressedAdd,
    this.onPressedCopy,
    this.onPressedDelete,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: inputFormComponentHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showDelete)
            Expanded(
              child: TextActionButton(
                title: '삭제',
                isDestructive: true,
                onPressed: onPressedDelete,
              ),
            ),
          if (showCopy)
            Expanded(
              child: TextActionButton(title: '복사', onPressed: onPressedCopy),
            ),
          if (showAdd)
            Expanded(
              child: TextActionButton(title: '추가', onPressed: onPressedAdd),
            ),
        ],
      ),
    );
  }
}
