import 'package:firebase_core/firebase_core.dart';

import 'package:studio_chance/common/exceptions/app_exception.dart';

/// [e]가 [Exception]이면 그대로 반환, 아니면 [Exception]으로 래핑
Exception toException(Object e) => e is Exception ? e : Exception(e.toString());

/// 오류의 종류와 코드. 원래 메시지에는 개인정보가 섞일 수 있어 넣지 않는다
String errorCodeOf(Object error) => switch (error) {
  AppException(:final code?) => '${error.runtimeType} ($code)',
  FirebaseException(:final plugin, :final code) =>
    '${error.runtimeType} ($plugin/$code)',
  _ => '${error.runtimeType}',
};
