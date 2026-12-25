import 'package:cupertino_ui/cupertino_ui.dart';

import 'package:studio_chance/common/enums/stats_period_unit.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/domain/entities/stats_period.dart';
import 'package:studio_chance/presentation/commons/widgets/picker_sheet.dart';

/// 통계 기간을 고르는 시트를 연다. 단위가 일이면 연·월을, 월이면 연도만 고른다.
///
/// Android의 날짜 선택 다이얼로그는 날짜까지 골라야 해서 두 플랫폼 모두 휠을 쓴다.
Future<void> showStatsPeriodPicker(
  BuildContext context, {
  required StatsPeriod period,
  required void Function(int year, int month) onSelected,
}) {
  return showCupertinoModalPopup<void>(
    context: context,
    builder: (_) =>
        StatsPeriodPickerSheet(period: period, onSelected: onSelected),
  );
}

class StatsPeriodPickerSheet extends StatefulWidget {
  const StatsPeriodPickerSheet({
    super.key,
    required this.period,
    required this.onSelected,
  });

  final StatsPeriod period;
  final void Function(int year, int month) onSelected;

  @override
  State<StatsPeriodPickerSheet> createState() => _StatsPeriodPickerSheetState();
}

class _StatsPeriodPickerSheetState extends State<StatsPeriodPickerSheet> {
  late int _year = widget.period.year;
  late int _month = widget.period.month;
  late final _yearController = FixedExtentScrollController(
    initialItem: _year - calendarMinYear,
  );
  late final _monthController = FixedExtentScrollController(
    initialItem: _month - 1,
  );

  @override
  void dispose() {
    _yearController.dispose();
    _monthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PickerSheet(
      onConfirm: () => widget.onSelected(_year, _month),
      // 글자 배율 1.0 고정: itemExtent(40)가 고정이라 커지면 항목이 잘린다
      child: MediaQuery.withNoTextScaling(
        child: Row(
          children: [
            Expanded(
              child: CupertinoPicker(
                scrollController: _yearController,
                itemExtent: 40,
                onSelectedItemChanged: (index) =>
                    _year = calendarMinYear + index,
                children: [
                  for (var y = calendarMinYear; y <= calendarMaxYear; y++)
                    Center(child: Text('$y년')),
                ],
              ),
            ),
            if (widget.period.unit == StatsPeriodUnit.day)
              Expanded(
                child: CupertinoPicker(
                  scrollController: _monthController,
                  itemExtent: 40,
                  onSelectedItemChanged: (index) => _month = index + 1,
                  children: [
                    for (var m = 1; m <= 12; m++) Center(child: Text('$m월')),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
