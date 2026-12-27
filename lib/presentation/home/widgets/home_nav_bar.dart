import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/widgets/nav_bar_chevron.dart';
import 'package:studio_chance/presentation/commons/widgets/picker_sheet.dart';
import 'package:studio_chance/presentation/commons/widgets/store_filter_icon.dart';
import 'package:studio_chance/presentation/commons/widgets/store_filter_modal.dart';
import 'package:studio_chance/presentation/commons/widgets/tab_stack.dart';
import 'package:studio_chance/presentation/providers/home_calendar_controller.dart';
import 'package:studio_chance/presentation/providers/home_store_filter_controller.dart';

/// 홈 화면 네비게이션 바
class HomeNavBar extends ConsumerWidget {
  const HomeNavBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(homeCalendarControllerProvider.notifier);
    final month = ref.watch(
      homeCalendarControllerProvider.select((s) => s.displayedMonth),
    );
    final isMonthlyCalendarVisible = ref.watch(
      homeCalendarControllerProvider.select((s) => s.isMonthlyCalendarVisible),
    );
    final selectedStartDate = ref.watch(
      homeCalendarControllerProvider.select((s) => s.selectedStartDate),
    );

    // 네비게이션 바에 표시할 연월 텍스트
    final monthText = '${month.year}년 ${month.month}월';
    // 탭에 다시 들어오면 다시 빌드해 오늘 날짜를 새로 구한다. 앱을 켠 채 자정을 넘길 수 있다
    TabScope.isActiveOf(context);
    final today = DateTime.now().day;
    final navBarHeight = Platform.isIOS ? homeNavBarHeight : kToolbarHeight;

    return Container(
      height: navBarHeight,
      color: context.systemBackground,
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Row(
        children: [
          // 좌측: 연월 + chevron 버튼
          CupertinoButton(
            minimumSize: Size.zero,
            padding: EdgeInsets.zero,
            onPressed: notifier.toggleMonthlyCalendar,
            child: SizedBox(
              height: navBarHeight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    monthText,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: context.label,
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  NavBarChevron(
                    isUp: isMonthlyCalendarVisible,
                    color: context.label,
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          // 우측: 버튼 3개
          Row(
            children: [
              // 날짜 Picker 버튼
              CupertinoButton(
                minimumSize: Size.zero,
                padding: EdgeInsets.zero,
                onPressed: () => _showDatePickerModal(
                  context: context,
                  notifier: notifier,
                  initialDate: selectedStartDate,
                ),
                child: SizedBox(
                  width: 44.0,
                  height: navBarHeight,
                  child: Center(
                    child: Icon(
                      CupertinoIcons.calendar_circle,
                      size: 28.0,
                      color: context.label,
                    ),
                  ),
                ),
              ),
              // 점포 필터 버튼
              CupertinoButton(
                minimumSize: Size.zero,
                padding: EdgeInsets.zero,
                onPressed: () => showStoreFilterModal(
                  context,
                  selectedIds: homeStoreFilterControllerProvider,
                  onToggle: (id) => ref
                      .read(homeStoreFilterControllerProvider.notifier)
                      .toggle(id),
                  onToggleAll: () => ref
                      .read(homeStoreFilterControllerProvider.notifier)
                      .toggleAll(),
                ),
                child: SizedBox(
                  width: 44.0,
                  height: navBarHeight,
                  child: Center(
                    child: StoreFilterIcon(
                      isFiltered: ref.watch(isHomeStoreFilteredProvider),
                    ),
                  ),
                ),
              ),
              // 오늘 날짜 원형 버튼
              CupertinoButton(
                minimumSize: Size.zero,
                padding: EdgeInsets.zero,
                onPressed: notifier.goToToday,
                child: SizedBox(
                  width: 44.0,
                  height: navBarHeight,
                  child: Center(
                    // 글자 배율 1.0 고정 (#58): 16pt 줄 높이가 원(24×24)을 꽉 채워
                    // 1.1배부터 두 자리 날짜가 줄바꿈된다. 원 크기는 디자인 고정값
                    child: MediaQuery.withNoTextScaling(
                      child: Container(
                        width: 24.0,
                        height: 24.0,
                        decoration: BoxDecoration(
                          color: context.label,
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$today',
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                fontWeight: FontWeight.normal,
                                color: context.systemBackground,
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// iOS: CupertinoModalPopup, Android: showDatePicker
Future<void> _showDatePickerModal({
  required BuildContext context,
  required HomeCalendarController notifier,
  required DateTime initialDate,
}) async {
  if (Platform.isIOS) {
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => _DatePickerSheet(
        initialDate: initialDate,
        onConfirm: notifier.selectDateFromPicker,
      ),
    );
  } else {
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(calendarMinYear),
      lastDate: DateTime(calendarMaxYear, 12, 31),
    );
    if (context.mounted && picked != null) {
      notifier.selectDateFromPicker(picked);
    }
  }
}

/// iOS 날짜 선택 피커 시트
class _DatePickerSheet extends StatefulWidget {
  const _DatePickerSheet({required this.initialDate, required this.onConfirm});

  final DateTime initialDate;
  final ValueChanged<DateTime> onConfirm;

  @override
  State<_DatePickerSheet> createState() => _DatePickerSheetState();
}

class _DatePickerSheetState extends State<_DatePickerSheet> {
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
  }

  @override
  Widget build(BuildContext context) {
    return PickerSheet(
      onConfirm: () => widget.onConfirm(_selectedDate),
      child: CupertinoDatePicker(
        mode: CupertinoDatePickerMode.date,
        initialDateTime: _selectedDate,
        minimumDate: DateTime(calendarMinYear),
        maximumDate: DateTime(calendarMaxYear, 12, 31),
        onDateTimeChanged: (date) => _selectedDate = date,
      ),
    );
  }
}
