import 'package:material_ui/material_ui.dart';
import 'package:studio_chance/constants/data_constants.dart';

extension IntTimeFormatter on int {
  /// 분(int)을 "HH:mm" 형식의 문자열로 변환
  /// 예: 600 -> "10:00", [minutesPerDay](자정 끝) -> "00:00"
  String get formattedTime {
    if (this == minutesPerDay) return '00:00';
    final int hour = this ~/ 60;
    final int minute = this % 60;
    final String hourStr = hour.toString().padLeft(2, '0');
    final String minuteStr = minute.toString().padLeft(2, '0');
    return '$hourStr:$minuteStr';
  }

  /// 분(int)을 "2시간 5분", "30분", "3시간" 형식의 길이로 변환
  String get formattedDuration {
    final hours = this ~/ 60;
    final rest = this % 60;
    if (hours == 0) return '$rest분';
    if (rest == 0) return '$hours시간';
    return '$hours시간 $rest분';
  }

  /// 분(int)을 Flutter의 TimeOfDay 객체로 변환
  /// ShowTimePicker의 initialTime에 넣을 때 유용함
  TimeOfDay get toTimeOfDay {
    return TimeOfDay(hour: this ~/ 60, minute: this % 60);
  }
}

extension TimeOfDayConverter on TimeOfDay {
  /// TimeOfDay를 분(int)으로 변환
  /// 저장할 때 유용함
  int get toMinutes => hour * 60 + minute;
}

extension DateTimeFormatter on DateTime {
  /// 요일 한 글자. 예: 월, 화, …, 일
  String get weekdayLabel =>
      const ['월', '화', '수', '목', '금', '토', '일'][weekday - 1];

  /// 날짜/시간을 "YYYY. MM. DD. (요일) [HH:mm]" 형식의 문자열로 변환.
  /// [dateOnly]가 true이면 시간 부분(HH:mm)을 생략한다.
  /// 예: 2026-07-27 14:30 -> "2026. 07. 27. (월) 14:30"
  String formattedDateTime({bool dateOnly = false}) {
    final date =
        '$year. ${month.toString().padLeft(2, '0')}. ${day.toString().padLeft(2, '0')}. ($weekdayLabel)';
    if (dateOnly) return date;
    return '$date ${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }
}
