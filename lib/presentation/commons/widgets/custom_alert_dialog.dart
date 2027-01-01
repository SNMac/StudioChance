import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:studio_chance/presentation/commons/extensions/context_route.dart';
import 'package:studio_chance/presentation/commons/extensions/string_extension.dart';
import 'package:studio_chance/presentation/commons/widgets/app_text.dart';

/// 취소/확인 버튼이 있는 공용 다이얼로그 함수
///
/// 본문 일부를 강조해야 하면 [content] 대신 [contentSpans]를 넘긴다.
/// 각 조각의 style은 기본 본문 스타일 위에 덧씌워진다.
///
/// 취소 버튼이 없는 창([showCancel]이 false)은 Android에서 바깥을 누르거나 뒤로 가기로 닫아도
/// 확인한 것으로 처리한다. 취소 버튼이 있으면 취소한 것이다.
///
/// 확인 창은 지금 보고 있는 탭 위에 뜬다. 예약 모달의 안내처럼 [context]의 화면을 보면서
/// 읽어야 하면 [waitsForTab]을 true로 한다. 다른 탭을 보고 있으면 돌아왔을 때 띄운다.
Future<void> showCustomAlertDialog({
  required BuildContext context,
  required String title,
  String? content,
  List<TextSpan>? contentSpans,
  String cancelText = '취소',
  String confirmText = '확인',
  bool showCancel = true,
  bool isDestructive = false,
  VoidCallback? onConfirmBeforePop,
  VoidCallback? onConfirmAfterPop,
  bool waitsForTab = false,
}) async {
  assert(
    content == null || contentSpans == null,
    'content와 contentSpans는 함께 쓸 수 없다',
  );
  if (waitsForTab && !context.isInVisibleTab) {
    await context.untilTabVisible();
    if (!context.mounted) return;
  }
  final colorScheme = Theme.of(context).colorScheme;
  final textTheme = Theme.of(context).textTheme;

  var isConfirmPressed = false;
  await showAdaptiveDialog<void>(
    context: context,
    builder: (dialogContext) {
      void onConfirmPressed() {
        isConfirmPressed = true;
        if (onConfirmBeforePop != null) onConfirmBeforePop();
        dialogContext.pop();
        if (onConfirmAfterPop != null) onConfirmAfterPop();
      }

      return AlertDialog.adaptive(
        title: AppText(title, style: textTheme.titleLarge),
        content: switch ((content, contentSpans)) {
          (final text?, _) => AppText(text, style: textTheme.labelLarge),
          (_, final spans?) => Text.rich(
            TextSpan(
              style: textTheme.labelLarge,
              children: [
                for (final span in spans)
                  (span.text ?? '').toZwjSpan(style: span.style),
              ],
            ),
          ),
          _ => null,
        },
        actions: [
          if (showCancel)
            if (Platform.isIOS)
              CupertinoButton(
                pressedOpacity: 1.0,
                padding: const EdgeInsetsDirectional.all(0),
                onPressed: () => dialogContext.pop(),
                child: Text(
                  cancelText,
                  style: textTheme.titleLarge?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              )
            else
              TextButton(
                onPressed: () => dialogContext.pop(),
                child: Text(
                  cancelText,
                  style: textTheme.titleLarge?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ),

          if (Platform.isIOS)
            CupertinoButton(
              pressedOpacity: 1.0,
              padding: const EdgeInsetsDirectional.all(0),
              onPressed: onConfirmPressed,
              child: Text(
                confirmText,
                style: textTheme.titleLarge?.copyWith(
                  color: isDestructive
                      ? colorScheme.error
                      : colorScheme.primary,
                ),
              ),
            )
          else
            TextButton(
              onPressed: onConfirmPressed,
              child: Text(
                confirmText,
                style: textTheme.titleLarge?.copyWith(
                  color: isDestructive
                      ? colorScheme.error
                      : colorScheme.primary,
                ),
              ),
            ),
        ],
      );
    },
  );

  if (showCancel || isConfirmPressed) return;
  // 알림을 누르거나 로그아웃되어 아래 화면이 함께 닫힐 때도 여기로 온다. 그때는 확인한 것이 아니다
  if (!context.mounted || !context.isCurrentScreen) return;
  onConfirmBeforePop?.call();
  onConfirmAfterPop?.call();
}
