import 'package:cupertino_ui/cupertino_ui.dart';

import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';

/// 취소·완료 버튼 아래에 휠 피커를 두는 시트. [showCupertinoModalPopup]으로 연다.
class PickerSheet extends StatelessWidget {
  const PickerSheet({super.key, required this.onConfirm, required this.child});

  /// 완료를 누르면 부른다. 시트는 이 위젯이 닫는다
  final VoidCallback onConfirm;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const double pickerHeight = 260.0;
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    return ColoredBox(
      color: context.systemBackground,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CupertinoButton(
                child: const Text('취소'),
                onPressed: () => Navigator.of(context).pop(),
              ),
              CupertinoButton(
                child: const Text('완료'),
                onPressed: () {
                  onConfirm();
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
          SizedBox(height: pickerHeight, child: child),
          SizedBox(height: bottomPadding),
        ],
      ),
    );
  }
}
