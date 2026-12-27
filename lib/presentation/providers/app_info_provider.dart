import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_app_installations/firebase_app_installations.dart';
import 'package:logger/logger.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_info_provider.g.dart';

/// 앱 이름·버전·빌드 번호
@Riverpod(keepAlive: true)
Future<PackageInfo> packageInfo(Ref ref) => PackageInfo.fromPlatform();

/// 이 기기의 FID(Firebase Installation ID). 구하지 못하면 null
///
/// 충돌 기록에도 같은 값을 붙이므로(`bootstrap.dart`), 문의한 사용자의 기록을 찾을 때 쓴다
@riverpod
Future<String?> installationId(Ref ref) async {
  try {
    return await FirebaseInstallations.instance.getId();
  } catch (e) {
    Logger().w('FID 조회 실패', error: e);
    return null;
  }
}

/// OS와 기기 모델 (예: `iOS 27.3`, `iPhone Air`)
typedef DeviceSummary = ({String os, String model});

/// 문의 메일에 채우는 기기 정보
@riverpod
Future<DeviceSummary> deviceSummary(Ref ref) async {
  final deviceInfo = DeviceInfoPlugin();

  if (Platform.isIOS) {
    final info = await deviceInfo.iosInfo;
    return (
      os: '${info.systemName} ${info.systemVersion}',
      model: info.modelName,
    );
  }
  final info = await deviceInfo.androidInfo;
  return (
    os: 'Android ${info.version.release}',
    model: '${info.manufacturer} ${info.model}',
  );
}
