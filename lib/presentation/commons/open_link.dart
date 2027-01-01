import 'package:flutter/services.dart';
import 'package:logger/logger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:studio_chance/presentation/commons/widgets/app_toast.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';

/// 웹 문서는 앱 위에 뜨는 인앱 브라우저로, 메일 주소(`mailto:`)는 메일 앱으로 연다.
/// 열 수 없으면 알리고 주소를 복사하게 한다
Future<void> openLink(BuildContext context, String url) async {
  final uri = Uri.parse(url);
  var isOpened = false;
  try {
    if (uri.isScheme('mailto')) {
      isOpened = await launchUrl(uri);
    } else {
      // 열지 못하면 예외가 난다. iOS는 다 불러오기 전에 닫아도 false를 돌려주므로 결과를 보지 않는다
      await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      isOpened = true;
    }
  } catch (e, stackTrace) {
    Logger().e('링크 열기 실패: $url', error: e, stackTrace: stackTrace);
  }
  if (isOpened || !context.mounted) return;
  await showLinkFailureDialog(context, uri);
}

/// [uri]를 열 수 없다고 알리고 주소를 복사하게 한다
Future<void> showLinkFailureDialog(BuildContext context, Uri uri) {
  final isMail = uri.isScheme('mailto');
  final address = isMail ? uri.path : uri.toString();
  return showCustomAlertDialog(
    context: context,
    title: isMail ? '메일 앱을 열 수 없습니다' : '페이지를 열 수 없습니다',
    content: isMail
        ? '아래 주소로 문의해 주세요.\n$address'
        : '아래 주소를 브라우저에서 열어 주세요.\n$address',
    cancelText: '닫기',
    confirmText: '주소 복사',
    onConfirmAfterPop: () {
      Clipboard.setData(ClipboardData(text: address));
      showAppToast(context, '복사했습니다');
    },
  );
}
