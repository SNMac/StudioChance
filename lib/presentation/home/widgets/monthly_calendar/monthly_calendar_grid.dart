import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/widgets/store_color_dot.dart';
import 'package:studio_chance/presentation/commons/widgets/tab_stack.dart';
import 'package:studio_chance/presentation/home/utils/calendar_day_kind.dart';
import 'package:studio_chance/presentation/providers/holiday_calendar_controller.dart';
import 'package:studio_chance/presentation/providers/home_calendar_controller.dart';

/// 이전/다음 달 날짜의 숫자와 점의 불투명도
const double _fadedOpacity = 0.3;

/// 월간 캘린더 날짜 그리드 (5행 × 7열 고정)
class MonthlyCalendarGrid extends ConsumerWidget {
  /// 표시할 연월 (day=1 고정)
  final DateTime displayedMonth;

  /// 날짜(자정)마다 점으로 그릴 점포 색
  final Map<DateTime, List<StoreColor>> reservationDots;

  const MonthlyCalendarGrid({
    super.key,
    required this.displayedMonth,
    required this.reservationDots,
  });

  /// 해당 월의 날짜 수 계산
  int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final year = displayedMonth.year;
    final month = displayedMonth.month;

    // 해당 월 1일의 요일 (일=0, 월=1, ..., 토=6)
    // Flutter DateTime.weekday: 월=1, ..., 일=7 → % 7 → 일=0
    final firstDayOfMonth = DateTime(year, month, 1);
    final startWeekday = firstDayOfMonth.weekday % 7;

    final totalDays = _daysInMonth(year, month);

    // 탭에 다시 들어오면 다시 빌드해 오늘 날짜를 새로 구한다. 앱을 켠 채 자정을 넘길 수 있다
    TabScope.isActiveOf(context);
    // 오늘 날짜 — 루프 밖에서 한 번만 계산 (35개 셀 공유)
    final today = DateTime.now();

    // 이전 달 정보
    final prevMonth = month == 1 ? 12 : month - 1;
    final prevYear = month == 1 ? year - 1 : year;
    final prevMonthDays = _daysInMonth(prevYear, prevMonth);

    // 선택된 3일 범위. 3일 캘린더를 넘길 때마다 바뀌므로, 점을 계산하는 부모 대신 여기서 구독한다
    final selectedStartDate = ref.watch(
      homeCalendarControllerProvider.select((s) => s.selectedStartDate),
    );
    final selectedDay1 = DateTime(
      selectedStartDate.year,
      selectedStartDate.month,
      selectedStartDate.day,
    );
    // 서머타임이 있는 시간대에서도 자정이 되도록 24시간을 더하지 않고 날짜로 만든다
    final selectedDay2 = DateTime(
      selectedDay1.year,
      selectedDay1.month,
      selectedDay1.day + 1,
    );
    final selectedDay3 = DateTime(
      selectedDay1.year,
      selectedDay1.month,
      selectedDay1.day + 2,
    );

    final holidays = ref.watch(
      holidayCalendarControllerProvider.select((s) => s.calendar),
    );

    return Column(
      children: List.generate(6, (row) {
        return Expanded(
          child: Row(
            children: List.generate(7, (col) {
              final cellIndex = row * 7 + col;

              // 날짜 및 현재 달 여부 결정
              final bool isCurrentMonth;
              final int day;
              final int cellYear;
              final int cellMonth;

              if (cellIndex < startWeekday) {
                // 이전 달 날짜
                isCurrentMonth = false;
                day = prevMonthDays - startWeekday + cellIndex + 1;
                cellYear = prevYear;
                cellMonth = prevMonth;
              } else if (cellIndex < startWeekday + totalDays) {
                // 현재 달 날짜
                isCurrentMonth = true;
                day = cellIndex - startWeekday + 1;
                cellYear = year;
                cellMonth = month;
              } else {
                // 다음 달 날짜
                isCurrentMonth = false;
                day = cellIndex - startWeekday - totalDays + 1;
                final nextMonth = month == 12 ? 1 : month + 1;
                final nextYear = month == 12 ? year + 1 : year;
                cellYear = nextYear;
                cellMonth = nextMonth;
              }

              final cellDate = DateTime(cellYear, cellMonth, day);
              // 첫 달과 마지막 달에는 캘린더 범위 밖의 날짜도 보인다
              final isInCalendar =
                  !cellDate.isBefore(calendarStart) &&
                  cellDate.isBefore(calendarEnd);

              // 오늘 날짜 판별 (today는 루프 밖에서 한 번만 계산)
              final bool isToday =
                  cellDate.year == today.year &&
                  cellDate.month == today.month &&
                  cellDate.day == today.day;

              // 기본 텍스트 색상 (요일·공휴일 기준)
              final baseColor = switch (calendarDayKindOf(cellDate, holidays)) {
                CalendarDayKind.sundayOrHoliday => context.systemRed,
                CalendarDayKind.saturday => context.systemBlue,
                CalendarDayKind.weekday => context.label,
              };

              // 선택 상태 결정
              final bool isSelected1 = cellDate == selectedDay1;
              final bool isSelected2 = cellDate == selectedDay2;
              final bool isSelected3 = cellDate == selectedDay3;

              // 이전/다음 달 날짜는 숫자와 점을 흐리게 한다. 선택한 첫째 날과 오늘은 흐리게 하지 않는다
              final isFaded = !isCurrentMonth && !isSelected1 && !isToday;

              BoxDecoration? decoration;
              Color finalTextColor = isFaded
                  ? baseColor.withValues(alpha: _fadedOpacity)
                  : baseColor;
              Widget? innerCircle;

              if (isSelected1) {
                if (isToday) {
                  // 오늘 & 선택: label 사각형 + systemBackground 원 + label 숫자
                  decoration = BoxDecoration(
                    color: context.label,
                    borderRadius: BorderRadius.circular(8),
                  );
                  innerCircle = Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: context.systemBackground,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$day',
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(fontSize: 16, color: context.label),
                    ),
                  );
                  finalTextColor = Colors.transparent; // innerCircle이 텍스트를 그림
                } else {
                  // 일반 날짜 선택: label 사각형 + systemBackground 숫자
                  decoration = BoxDecoration(
                    color: context.label,
                    borderRadius: BorderRadius.circular(8),
                  );
                  finalTextColor = context.systemBackground;
                }
              } else if (isSelected2 || isSelected3) {
                decoration = BoxDecoration(
                  color: context.secondarySystemFill,
                  borderRadius: BorderRadius.circular(8),
                );
              } else if (isToday) {
                // 오늘 & 미선택: label 원 + systemBackground 숫자
                innerCircle = Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: context.label,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$day',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 16,
                      color: context.systemBackground,
                    ),
                  ),
                );
                finalTextColor = Colors.transparent; // innerCircle이 텍스트를 그림
              }

              final storeColors = reservationDots[cellDate];

              return Expanded(
                child: CupertinoButton(
                  minimumSize: Size.zero,
                  padding: EdgeInsets.zero,
                  onPressed: isInCalendar
                      ? () => ref
                            .read(homeCalendarControllerProvider.notifier)
                            .selectDateFromMonthly(cellDate)
                      : null,
                  child: Center(
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: decoration,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          innerCircle ??
                              Text(
                                '$day',
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(
                                      fontSize: 16,
                                      color: finalTextColor,
                                    ),
                              ),
                          if (storeColors != null)
                            Positioned(
                              bottom: 2,
                              child: isFaded
                                  ? Opacity(
                                      opacity: _fadedOpacity,
                                      child: _ReservationDotRow(storeColors),
                                    )
                                  : _ReservationDotRow(storeColors),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }
}

/// 그날 예약이 있는 점포의 색 점. 다 그리지 못한 점포가 있으면 뒤에 `+`를 붙인다
class _ReservationDotRow extends StatelessWidget {
  const _ReservationDotRow(this.storeColors);

  final List<StoreColor> storeColors;

  @override
  Widget build(BuildContext context) {
    // `+`가 점보다 커도 점의 위치가 다른 칸과 같도록 높이를 고정한다
    return SizedBox(
      height: monthlyCalendarDotSize,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          for (final color in storeColors.take(monthlyCalendarMaxDotCount))
            StoreColorDot(color: color, size: monthlyCalendarDotSize),
          if (storeColors.length > monthlyCalendarMaxDotCount)
            // 선택한 날의 반전된 배경에서도 보이도록 배경에 따라 바뀌지 않는 회색을 쓴다
            const Icon(
              CupertinoIcons.plus,
              size: monthlyCalendarDotSize + 1,
              color: CupertinoColors.systemGrey,
            ),
        ],
      ),
    );
  }
}
