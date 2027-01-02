import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import 'package:studio_chance/common/utils/date_time_calendar_days.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/presentation/commons/extensions/phone_formatter.dart';
import 'package:studio_chance/presentation/commons/extensions/price_formatter.dart';
import 'package:studio_chance/presentation/commons/extensions/time_formatter.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/memo_text_field.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_date_time_button.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_switch_button.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_text_field.dart';

/// 예약 창을 닫기 전에 버려도 되는지 물을지 정하는 규칙 — 예약 등록 창과 예약 수정 창이 공유한다.
extension ReservationInputComparison on Reservation {
  /// 예약 창에서 입력하는 값이 [other]와 같은지. 요금은 입력한 값으로 다시 계산하므로 비교하지 않는다.
  ///
  /// 저장할 때 다듬는 이름과 연락처는 다듬은 값으로 비교한다. 공간을 고르지 않은 예약은 화면에
  /// 보이는 대로 [spaceOptions]의 첫 번째 공간으로 본다.
  bool hasSameInputAs(Reservation other, List<SpaceOption> spaceOptions) =>
      storeSummary.id == other.storeSummary.id &&
      spaceOptions.spaceFor(spaceOptionId)?.id ==
          spaceOptions.spaceFor(other.spaceOptionId)?.id &&
      status == other.status &&
      customerName.trim() == other.customerName.trim() &&
      headCount == other.headCount &&
      customerPhone.formattedPhone == other.customerPhone.formattedPhone &&
      memo == other.memo &&
      isAllDay == other.isAllDay &&
      startTime.isAtSameMomentAs(other.startTime) &&
      endTime.isAtSameMomentAs(other.endTime) &&
      platform == other.platform &&
      paymentMethod == other.paymentMethod &&
      priceAdjustment == other.priceAdjustment;
}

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

/// 추가 요금/할인 입력 — 예약 등록 창과 예약 수정 창이 공유한다.
///
/// 입력하는 동안에는 '원'을 떼고, 마치면 붙인다. 금액은 [amountOf]로 읽는다.
class ReservationAdjustmentField extends StatefulWidget {
  const ReservationAdjustmentField({
    super.key,
    required this.controller,
    this.onChanged,
  });

  final TextEditingController controller;
  final VoidCallback? onChanged;

  /// 입력란에 처음 넣을 글. 금액이 없으면 비워 둔다
  static String textOf(int amount) => amount != 0 ? amount.formattedPrice : '';

  static int amountOf(TextEditingController controller) =>
      int.tryParse(unformatPrice(controller.text)) ?? 0;

  @override
  State<ReservationAdjustmentField> createState() =>
      _ReservationAdjustmentFieldState();
}

class _ReservationAdjustmentFieldState
    extends State<ReservationAdjustmentField> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    final controller = widget.controller;
    final String text;
    if (_focusNode.hasFocus) {
      text = controller.text.replaceAll('원', '');
    } else {
      final amount = ReservationAdjustmentField.amountOf(controller);
      if (amount == 0) return;
      text = amount.formattedPrice;
    }
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TitleTextField(
      title: '추가 요금/할인',
      controller: widget.controller,
      focusNode: _focusNode,
      onChanged: (_) => widget.onChanged?.call(),
      useTabularFigures: true,
      keyboardType: const TextInputType.numberWithOptions(signed: true),
      inputFormatters: [const PriceInputFormatter(allowNegative: true)],
    );
  }
}
