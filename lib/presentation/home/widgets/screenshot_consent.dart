import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/presentation/commons/consent_notice/consent_notice.dart';
import 'package:studio_chance/presentation/commons/consent_notice/consent_notice_body.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/context_route.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/custom_app_bar.dart';
import 'package:studio_chance/presentation/commons/widgets/confirm_bar.dart';
import 'package:studio_chance/presentation/commons/widgets/error_dialog.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/consent_controller.dart';

/// 사용자 정보를 다시 읽는 것을 기다리는 최대 시간 ([_hasAgreed])
const _userReloadTimeout = Duration(seconds: 3);

/// 스크린샷을 보내도 되는지 확인한다. 동의하지 않았으면 물어보고, 동의하면 계정에 저장한다 (ADR-0010)
///
/// 스크린샷 자동 입력은 사진을 고르기 전에 이 함수가 true일 때만 이어 간다.
/// - 거절하거나 화면을 닫으면 false. 저장하지 않으므로 다음에 다시 묻는다
/// - 저장하지 못하면 알리고 false. 기록이 없는 동의로는 보내지 않는다
/// - 동의했는지 읽지 못해도 알리고 false. 다시 물으면 거절해도 저장된 동의가 남아 다음에 묻지 않고 보낸다
Future<bool> ensureScreenshotConsent(
  BuildContext context,
  WidgetRef ref,
) async {
  try {
    if (await _hasAgreed(ref)) return true;
  } catch (e) {
    Logger().w('사용자 정보를 읽지 못해 스크린샷 전송 동의를 확인하지 못함', error: e);
    if (context.mounted) showErrorDialog(context, e);
    return false;
  }
  if (!context.mounted || !context.isInVisibleTab) return false;

  final isAgreed = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const _ScreenshotConsentPage(),
    ),
  );
  if (isAgreed != true || !context.mounted) return false;

  // 저장하지 못하면 알린다
  final subscription = ref.listenManual(consentControllerProvider, (_, next) {
    next.whenOrNull(
      error: (e, _) {
        if (context.mounted) showErrorDialog(context, e);
      },
    );
  });
  try {
    return await ref
        .read(consentControllerProvider.notifier)
        .save(ConsentType.screenshot, isAgreed: true);
  } finally {
    subscription.close();
  }
}

/// 계정에 저장된 동의. 방금 철회했으면 사용자 정보를 다시 읽는 동안 이전 값이 남아 있으므로 다 읽을
/// 때까지 기다린다. 읽지 못하면 예외를 던진다
Future<bool> _hasAgreed(WidgetRef ref) async {
  final user = await ref
      .read(currentUserProvider.future)
      .timeout(
        _userReloadTimeout,
        onTimeout: () => throw UserNetworkException(message: '사용자 정보 조회 시간 초과'),
      );
  return user?.hasAgreedTo(ConsentType.screenshot) ?? false;
}

/// 무엇을 어디로 보내는지 모두 보여주고 동의를 받는 전체 화면. 동의하면 true로 닫힌다
class _ScreenshotConsentPage extends StatelessWidget {
  const _ScreenshotConsentPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.systemBackground,
      appBar: CustomAppBar(title: screenshotNotice.title),
      body: Column(
        children: [
          const Expanded(
            child: ConsentNoticeBody(
              notice: screenshotNotice,
              headline: '스크린샷을 Google로 보낼까요?',
            ),
          ),
          ConfirmBar(
            cancelLabel: '동의 안 함',
            confirmLabel: '동의하고 계속',
            onCancel: () => Navigator.pop(context, false),
            onConfirm: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
  }
}
