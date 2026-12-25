import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/enums/stats_period_unit.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/widgets/nav_bar_chevron.dart';
import 'package:studio_chance/presentation/commons/widgets/store_filter_modal.dart';
import 'package:studio_chance/presentation/providers/stats_period_controller.dart';
import 'package:studio_chance/presentation/providers/stats_store_filter_controller.dart';
import 'package:studio_chance/presentation/stats/utils/stats_formatter.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_period_picker_sheet.dart';

/// 예약 통계 네비게이션 바 — 기간 선택, 기간 단위, 점포 필터
class StatsNavBar extends ConsumerWidget {
  const StatsNavBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(statsPeriodControllerProvider);
    final navBarHeight = Platform.isIOS ? homeNavBarHeight : kToolbarHeight;
    // 전체 기간은 고를 것이 없다
    final canPickPeriod = period.unit != StatsPeriodUnit.year;

    return Container(
      height: navBarHeight,
      padding: const EdgeInsetsDirectional.only(
        start: horizontalPadding,
        end: 8,
      ),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: CupertinoButton(
                minimumSize: Size.zero,
                padding: EdgeInsets.zero,
                onPressed: canPickPeriod
                    ? () => showStatsPeriodPicker(
                        context,
                        period: period,
                        onSelected: (year, month) => ref
                            .read(statsPeriodControllerProvider.notifier)
                            .selectYearMonth(year, month),
                      )
                    : null,
                child: SizedBox(
                  height: navBarHeight,
                  // 좁은 기기에서 글자 배율이 크면 단위 버튼에 밀리므로 줄여서 담는다
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        Text(
                          period.title,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: context.label),
                        ),
                        if (canPickPeriod)
                          NavBarChevron(isUp: false, color: context.label),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 132,
            // 글자 배율 1.0 고정: 폭이 고정이고, iOS 세그먼트 컨트롤도 Dynamic Type을 따르지 않는다
            child: MediaQuery.withNoTextScaling(
              child: CupertinoSlidingSegmentedControl<StatsPeriodUnit>(
                groupValue: period.unit,
                backgroundColor: context.tertiarySystemFill,
                onValueChanged: (unit) {
                  if (unit == null) return;
                  ref
                      .read(statsPeriodControllerProvider.notifier)
                      .selectUnit(unit);
                },
                children: {
                  for (final unit in StatsPeriodUnit.values)
                    unit: Text(
                      unit.displayName,
                      style: TextStyle(
                        fontSize: 13,
                        color: context.label,
                        fontWeight: unit == period.unit
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                },
              ),
            ),
          ),
          CupertinoButton(
            minimumSize: Size.zero,
            padding: EdgeInsets.zero,
            onPressed: () => showStoreFilterModal(
              context,
              selectedIds: statsSelectedStoreIdsProvider,
              onToggle: (id) => ref
                  .read(statsStoreFilterControllerProvider.notifier)
                  .toggle(id),
              onToggleAll: () => ref
                  .read(statsStoreFilterControllerProvider.notifier)
                  .toggleAll(),
            ),
            child: SizedBox(
              width: 44,
              height: navBarHeight,
              child: Icon(
                CupertinoIcons.line_horizontal_3_decrease_circle,
                size: 28,
                color: context.label,
                semanticLabel: '점포 필터',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
