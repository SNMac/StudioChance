import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/price_formatter.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_caption.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_row.dart';

/// iOS의 현재 systemTeal. `CupertinoColors.systemTeal`은 iOS 14 이전 색이라 디자인과 다르다
const _teal = CupertinoDynamicColor.withBrightness(
  color: Color(0xFF30B0C7),
  darkColor: Color(0xFF40C8E0),
);

/// 플랫폼별 확정 예약의 건수와 비율. 확정 예약이 하나 이상일 때만 쓴다
class StatsPlatformCard extends StatelessWidget {
  const StatsPlatformCard({super.key, required this.stats});

  final ReservationStats stats;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final valueStyle = textTheme.bodyLarge?.copyWith(
      fontWeight: FontWeight.normal,
    );
    final total = stats.confirmed.count;
    final entries = stats.platformCounts.entries.toList();

    Widget rowOf(ReservationPlatform platform, int count) => StatsRow(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _colorOf(context, platform),
          ),
        ),
        Expanded(
          child: Text(
            platform.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyLarge,
          ),
        ),
        Text(
          '${count.formattedAmount}건',
          style: valueStyle?.copyWith(color: context.secondaryLabel),
        ),
        // 건수의 오른쪽 끝을 줄마다 맞춘다. 100%는 이보다 넓어 고정 폭으로 두지 않는다
        ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: MediaQuery.textScalerOf(context).scale(40),
          ),
          child: Text(
            '${(count / total * 100).round()}%',
            textAlign: TextAlign.end,
            style: valueStyle,
          ),
        ),
      ],
    );

    return GroupedFormContainer(
      header: const GroupedFormCaption.header('플랫폼별 예약'),
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                horizontalPadding,
                16,
                horizontalPadding,
                4,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Row(
                  spacing: 2,
                  children: [
                    for (final MapEntry(:key, :value) in entries)
                      if (value > 0)
                        Expanded(
                          flex: value,
                          child: Container(
                            height: 8,
                            color: _colorOf(context, key),
                          ),
                        ),
                  ],
                ),
              ),
            ),
            rowOf(entries.first.key, entries.first.value),
          ],
        ),
        for (final MapEntry(:key, :value) in entries.skip(1)) rowOf(key, value),
      ],
    );
  }

  Color _colorOf(BuildContext context, ReservationPlatform platform) =>
      switch (platform) {
        ReservationPlatform.naver => context.systemBlue,
        ReservationPlatform.spaceCloud => CupertinoDynamicColor.resolve(
          CupertinoColors.systemPink,
          context,
        ),
        ReservationPlatform.yanolja => CupertinoDynamicColor.resolve(
          _teal,
          context,
        ),
        ReservationPlatform.other => CupertinoDynamicColor.resolve(
          CupertinoColors.systemGrey,
          context,
        ),
      };
}
