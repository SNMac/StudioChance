import 'package:flutter/services.dart';

extension StringPhoneFormatter on String {
  /// 숫자만 추출 후 "국번-중간-뒤4" 형식으로 변환. 국번은 앞 3자리, 서울 지역번호(02)는
  /// 앞 2자리, 안심번호(050X)는 앞 4자리다
  /// 예: "01012345678" → "010-1234-5678", "0101234567" → "010-123-4567",
  /// "0212345678" → "02-1234-5678", "050712345678" → "0507-1234-5678"
  String get formattedPhone {
    final digits = replaceAll(RegExp(r'[^0-9]'), '');
    return _formatPhoneDigits(digits);
  }

  /// 가운데 자리를 가린 전화번호. 형식에 맞지 않는 번호는 앞자리만 남긴다
  /// 예: "01012345678" → "010-****-5678"
  String get maskedPhone {
    final parts = formattedPhone.split('-');
    if (parts.length < 2) return '****';
    return [parts.first, '****', if (parts.length == 3) parts.last].join('-');
  }
}

/// 예약 플랫폼이 알려주는 안심번호(050X)인지. 국번이 4자리라 한 자리 더 길다
bool _isSafetyNumber(String digits) => digits.startsWith('050');

/// 국번의 자릿수
int _prefixLengthOf(String digits) {
  if (_isSafetyNumber(digits)) return 4;
  return digits.startsWith('02') ? 2 : 3;
}

String _formatPhoneDigits(String digits) {
  final prefixLength = _prefixLengthOf(digits);
  if (digits.length <= prefixLength) return digits;
  final prefix = digits.substring(0, prefixLength);
  final rest = digits.substring(prefixLength);
  if (rest.length <= 4) return '$prefix-$rest';
  final last4 = rest.substring(rest.length - 4);
  final middle = rest.substring(0, rest.length - 4);
  return '$prefix-$middle-$last4';
}

/// 전화번호 입력 시 자동 하이픈 포맷터 (국번-중간-뒤4 규칙, 최대 11자리·안심번호는 12자리)
class PhoneNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > (_isSafetyNumber(digits) ? 12 : 11)) return oldValue;
    final formatted = _formatPhoneDigits(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
