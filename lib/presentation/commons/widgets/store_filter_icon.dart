import 'package:cupertino_ui/cupertino_ui.dart';

import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';

/// 네비게이션 바의 점포 필터 아이콘. 뺀 점포가 있으면 채워진 모양이다 — 홈과 예약 통계가
/// 함께 쓴다
class StoreFilterIcon extends StatelessWidget {
  const StoreFilterIcon({super.key, required this.isFiltered});

  /// 뺀 점포가 있는지
  final bool isFiltered;

  @override
  Widget build(BuildContext context) {
    return Icon(
      isFiltered
          ? CupertinoIcons.line_horizontal_3_decrease_circle_fill
          : CupertinoIcons.line_horizontal_3_decrease_circle,
      size: 28,
      color: context.label,
      semanticLabel: isFiltered ? '점포 필터, 뺀 점포 있음' : '점포 필터',
    );
  }
}
