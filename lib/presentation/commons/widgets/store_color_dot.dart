import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/presentation/commons/extensions/store_color_extensions.dart';

/// 점포 색상 점 (기본 8×8)
class StoreColorDot extends StatelessWidget {
  const StoreColorDot({super.key, required this.color, this.size = 8});

  final StoreColor color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color(color.foregroundColorValue),
      ),
    );
  }
}
