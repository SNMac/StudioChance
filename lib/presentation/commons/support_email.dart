import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:studio_chance/common/exceptions/app_exception.dart';
import 'package:studio_chance/constants/app_constants.dart';
import 'package:studio_chance/presentation/commons/widgets/app_toast.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/providers/app_info_provider.dart';

/// 문의 메일을 쓰도록 메일 앱을 연다. 열 수 없으면 알리고 주소를 복사하게 한다
///
/// [error]를 넘기면 그 오류 코드를 본문에 함께 채운다.
Future<void> openSupportEmail(
  BuildContext context,
  WidgetRef ref, {
  Object? error,
}) async {
  var isOpened = false;
  try {
    final uri = supportEmailUri(
      packageInfo: await ref.read(packageInfoProvider.future),
      device: await ref.read(deviceSummaryProvider.future),
      installationId: await ref.read(installationIdProvider.future),
      error: error,
    );
    isOpened = await launchUrl(uri);
  } catch (e) {
    Logger().e('문의 메일 열기 실패', error: e);
  }
  if (isOpened || !context.mounted) return;

  // 메일 앱이 없거나 계정을 설정하지 않은 기기
  await showCustomAlertDialog(
    context: context,
    title: '메일 앱을 열 수 없습니다',
    content: '아래 주소로 문의해 주세요.\n$supportEmail',
    cancelText: '닫기',
    confirmText: '주소 복사',
    onConfirmAfterPop: () {
      Clipboard.setData(const ClipboardData(text: supportEmail));
      showAppToast(context, '복사했습니다');
    },
  );
}

/// 앱·기기 정보와 오류 코드를 본문에 채운 문의 메일 주소(`mailto:`)
///
/// 기기 ID([installationId])로 Crashlytics에서 이 사용자의 충돌 기록을 찾는다 (docs/operations.md)
Uri supportEmailUri({
  required PackageInfo packageInfo,
  required DeviceSummary device,
  required String? installationId,
  Object? error,
}) {
  final deviceIdLine = installationId == null ? '' : '기기 ID: $installationId\n';
  final errorLine = error == null ? '' : '오류 코드: ${_errorCodeOf(error)}\n';
  final body =
      '''
앱 이름: ${packageInfo.appName}
앱 버전: ${packageInfo.version}
앱 빌드: ${packageInfo.buildNumber}
OS 버전: ${device.os}
기기 모델: ${device.model}
$deviceIdLine$errorLine
점선 아래에 내용을 입력해 주세요. (위 정보가 정확하지 않으면 수정해 주세요.)
--------------------------------------


''';

  // Uri의 queryParameters는 공백을 +로 바꿔 메일 본문에 그대로 보이므로 직접 인코딩한다
  final query = {
    'subject': '${packageInfo.appName} 문의 사항',
    'body': body,
  }.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&');

  return Uri(scheme: 'mailto', path: supportEmail, query: query);
}

/// 예외 이름과 원본 코드. 원본 메시지는 개인정보가 섞일 수 있어 넣지 않는다
String _errorCodeOf(Object error) => switch (error) {
  AppException(:final code?) => '${error.runtimeType} ($code)',
  _ => '${error.runtimeType}',
};
