import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:studio_chance/common/enums/reservation_status.dart';

/// 예약 상태 아이콘. 캘린더의 예약 셀과 예약 시트가 함께 쓴다
class ReservationStatusIcon extends StatelessWidget {
  const ReservationStatusIcon({
    super.key,
    required this.status,
    required this.size,
    this.color,
  });

  final ReservationStatus status;
  final double size;

  /// 생략하면 주변 [IconTheme]의 색을 쓴다
  final Color? color;

  /// CupertinoIcons의 원은 글리프 상자의 약 85%만 차지한다.
  /// 상자를 꽉 채우는 점선 원과 지름을 맞추려고 그만큼 키워서 그린다.
  static const double _glyphScale = 1 / 0.854;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? IconTheme.of(context).color!;

    return switch (status) {
      ReservationStatus.confirmed => _buildGlyph(
        CupertinoIcons.checkmark_circle_fill,
        color,
      ),
      // CupertinoIcons에 점선 원이 없어 직접 그린 SVG를 쓴다.
      ReservationStatus.pending => SvgPicture.asset(
        'assets/images/icons/circle_dashed.svg',
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      ),
      ReservationStatus.canceled => _buildGlyph(CupertinoIcons.nosign, color),
    };
  }

  Widget _buildGlyph(IconData icon, Color color) => Transform.scale(
    scale: _glyphScale,
    child: Icon(icon, size: size, color: color),
  );
}
