import 'package:collection/collection.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/price_formatter.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_caption.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/stats/widgets/rolling_number_text.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_motion.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_row.dart';

/// iOS의 현재 systemTeal. `CupertinoColors.systemTeal`은 iOS 14 이전 색이라 디자인과 다르다
const _teal = CupertinoDynamicColor.withBrightness(
  color: Color(0xFF30B0C7),
  darkColor: Color(0xFF40C8E0),
);

/// 비율 막대 전체의 flex. 비율을 이만큼 잘게 나눠 정수로 바꾼다
const int _ratioBarFlex = 10000;

/// 비율을 정수로 바꾸며 생기는 오차. 이만큼 남은 것은 빈 곳이 아니다
final int _ratioBarRoundingError = ReservationPlatform.values.length;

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
        RollingNumberText(
          '${count.formattedAmount}건',
          style: valueStyle?.copyWith(color: context.secondaryLabel),
        ),
        // 건수의 오른쪽 끝을 줄마다 맞춘다. 100%는 이보다 넓어 고정 폭으로 두지 않는다
        ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: MediaQuery.textScalerOf(context).scale(40),
          ),
          child: RollingNumberText(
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
                child: AnimatedStatsBars<ReservationPlatform>(
                  lengths: {
                    for (final MapEntry(:key, :value) in entries)
                      key: value / total,
                  },
                  builder: _buildRatioBar,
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

  Widget _buildRatioBar(
    BuildContext context,
    Map<ReservationPlatform, double> ratios,
  ) {
    int flexOf(double ratio) => (ratio * _ratioBarFlex).round();
    final flexes = ratios.map((key, value) => MapEntry(key, flexOf(value)));
    // 처음에 0에서 자라는 동안 남는 오른쪽 빈 곳
    final rest = _ratioBarFlex - flexes.values.sum;

    return SizedBox(
      height: 8,
      child: Row(
        spacing: 2,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final MapEntry(key: platform, value: flex) in flexes.entries)
            if (flex > 0)
              Expanded(
                flex: flex,
                child: ColoredBox(color: _colorOf(context, platform)),
              ),
          if (rest > _ratioBarRoundingError) Spacer(flex: rest),
        ],
      ),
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
