import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/constants/ui_constants.dart';

/// 통계 카드의 한 줄. 높이는 [inputFormComponentHeight]에서 시작해 글자 배율만큼 커진다
class StatsRow extends StatelessWidget {
  const StatsRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: inputFormComponentHeight),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: horizontalPadding,
          vertical: 12,
        ),
        child: Row(spacing: 8, children: children),
      ),
    );
  }
}
