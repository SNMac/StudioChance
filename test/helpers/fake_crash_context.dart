import 'package:studio_chance/common/utils/crash_context.dart';

/// Crashlytics에 보낼 내용을 모아 둔다
class FakeCrashContext implements CrashContext {
  final logs = <String>[];
  final keys = <String, String>{};

  @override
  void log(String message) => logs.add(message);

  @override
  void setKey(String key, String value) => keys[key] = value;
}
