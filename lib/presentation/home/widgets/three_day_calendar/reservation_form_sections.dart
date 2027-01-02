import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import 'package:studio_chance/common/utils/date_time_calendar_days.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/presentation/commons/extensions/phone_formatter.dart';
import 'package:studio_chance/presentation/commons/extensions/time_formatter.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/memo_text_field.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_date_time_button.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_switch_button.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_text_field.dart';

/// 예약자 정보 입력 — 예약 등록 창과 예약 수정 창이 공유한다.
class ReservationCustomerSection extends StatelessWidget {
  const ReservationCustomerSection({
    super.key,
    required this.nameController,
    required this.headCountController,
    required this.phoneController,
    required this.memoController,
    required this.onChanged,
    required this.onHeadCountChanged,
  });

  final TextEditingController nameController;
  final TextEditingController headCountController;
  final TextEditingController phoneController;
  final TextEditingController memoController;

  /// 예약자명이나 연락처를 고치면 부른다
  final VoidCallback onChanged;
  final VoidCallback onHeadCountChanged;

  @override
  Widget build(BuildContext context) {
    return GroupedFormContainer(
      children: [
        TitleTextField(
          title: '예약자명',
          controller: nameController,
          onChanged: (_) => onChanged(),
          keyboardType: TextInputType.name,
          autocorrect: false,
        ),
        TitleTextField(
          title: '인원',
          controller: headCountController,
          onChanged: (_) => onHeadCountChanged(),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        TitleTextField(
          title: '연락처',
          controller: phoneController,
          onChanged: (_) => onChanged(),
          keyboardType: TextInputType.phone,
          inputFormatters: [PhoneNumberInputFormatter()],
        ),
        MemoTextField(
          placeholder: '메모',
          controller: memoController,
          maxLength: maxMemoCharCount,
          inputFormatters: [LengthLimitingTextInputFormatter(maxMemoCharCount)],
        ),
      ],
    );
  }
}

/// 예약 일시 입력 — 예약 등록 창과 예약 수정 창이 공유한다.
class ReservationPeriodSection extends StatelessWidget {
  const ReservationPeriodSection({
    super.key,
    required this.isAllDay,
    required this.startTime,
    required this.endTime,
    required this.isStartPickerOpen,
    required this.isEndPickerOpen,
    required this.onAllDayChanged,
    required this.onStartPickerToggled,
    required this.onEndPickerToggled,
    required this.onStartPicked,
    required this.onEndPicked,
  });

  final bool isAllDay;
  final DateTime startTime;

  /// 하루종일이면 마지막 날의 다음 날 자정
  final DateTime endTime;
  final bool isStartPickerOpen;
  final bool isEndPickerOpen;
  final ValueChanged<bool> onAllDayChanged;
  final VoidCallback onStartPickerToggled;
  final VoidCallback onEndPickerToggled;
  final ValueChanged<DateTime> onStartPicked;

  /// 휠에서 고른 값을 그대로 넘긴다. 하루종일이면 [endTime]과 달리 마지막 날이다
  final ValueChanged<DateTime> onEndPicked;

  @override
  Widget build(BuildContext context) {
    // 종일 이벤트 picker 표시용: endTime은 다음날 자정(exclusive)이므로 -1일 보정
    final displayEndTime = isAllDay ? endTime.addCalendarDays(-1) : endTime;

    return GroupedFormContainer(
      children: [
        TitleSwitchButton(
          title: '하루종일',
          value: isAllDay,
          onChanged: onAllDayChanged,
        ),
        TitleDateTimeButton(
          title: isAllDay ? '입실 일' : '입실 일시',
          content: startTime.formattedDateTime(dateOnly: isAllDay),
          isOpen: isStartPickerOpen,
          onPressed: onStartPickerToggled,
          mode: isAllDay
              ? CupertinoDatePickerMode.date
              : CupertinoDatePickerMode.dateAndTime,
          initialDateTime: startTime,
          minimumDateTime: earliestReservationStart,
          maximumDateTime: isAllDay ? calendarLastDay : latestReservationStart,
          onDateTimeChanged: onStartPicked,
        ),
        TitleDateTimeButton(
          title: isAllDay ? '퇴실 일' : '퇴실 일시',
          content: displayEndTime.formattedDateTime(dateOnly: isAllDay),
          isOpen: isEndPickerOpen,
          onPressed: onEndPickerToggled,
          mode: isAllDay
              ? CupertinoDatePickerMode.date
              : CupertinoDatePickerMode.dateAndTime,
          initialDateTime: displayEndTime,
          minimumDateTime: isAllDay ? calendarStart : earliestReservationEnd,
          maximumDateTime: isAllDay ? calendarLastDay : latestReservationEnd,
          onDateTimeChanged: onEndPicked,
        ),
      ],
    );
  }
}
