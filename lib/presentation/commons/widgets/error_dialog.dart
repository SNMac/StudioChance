import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/exceptions/app_exception.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';

/// 실패를 사용자에게 알린다. 스스로 취소한 것처럼 알릴 필요가 없는
/// 에러(`isSilentable`)는 넘어간다
void showErrorDialog(BuildContext context, Object error) {
  if (!context.mounted) return;
  if (error is AppException && !error.isSilentable) {
    showCustomAlertDialog(
      context: context,
      title: error.title,
      content: error.content,
      showCancel: false,
    );
  } else if (error is! AppException) {
    showCustomAlertDialog(
      context: context,
      title: '오류',
      content: '잠시 후 다시 시도해 주세요.',
      showCancel: false,
    );
  }
}
