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

/// 점포 생성·가입 신청·닉네임 설정의 실패를 알린다. 예상하지 못한 오류면 문의할 때 전할 수 있게
/// 원래 메시지를 함께 보여준다
void showErrorDetailDialog(BuildContext context, Object error) {
  final (title, content) = error is AppException
      ? (error.title, error.content)
      : ('에러가 발생했습니다', '개발자에게 문의해 주세요.\n(${error.toString()})');
  showCustomAlertDialog(
    context: context,
    title: title,
    content: content,
    showCancel: false,
  );
}
