import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:studio_chance/constants/app_constants.dart';
import 'package:studio_chance/presentation/commons/widgets/app_toast.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_navigation_button.dart';
import 'package:studio_chance/presentation/my_page/support_email.dart';
import 'package:studio_chance/presentation/providers/app_info_provider.dart';
import 'package:studio_chance/router/router_path.dart';

/// 마이페이지 하단 — 문의·리뷰 카드와 버전·개인정보 설정·라이선스 카드
class AppInfoSection extends ConsumerWidget {
  const AppInfoSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packageInfo = ref.watch(packageInfoProvider).asData?.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 24,
      children: [
        GroupedFormContainer(
          children: [
            TitleNavigationButton(
              title: '문의하기',
              onPressed: () => _openSupportEmail(context, ref),
            ),
            TitleNavigationButton(
              title: '리뷰 및 별점 주기',
              // TODO: #123 - 스토어에 앱이 등록되면 리뷰 화면으로 연결한다
              onPressed: () => showAppToast(context, '준비 중입니다'),
            ),
          ],
        ),
        GroupedFormContainer(
          children: [
            TitleNavigationButton(
              title: '버전',
              content: packageInfo?.version ?? '',
              isChangeable: true,
              showChevron: false,
            ),
            TitleNavigationButton(
              title: '개인정보 설정',
              onPressed: () => context.push(SCRoute.privacySettings.fullPath),
            ),
            TitleNavigationButton(
              title: '오픈소스 라이선스',
              onPressed: () => showLicensePage(
                context: context,
                applicationName: packageInfo?.appName,
                applicationVersion: packageInfo?.version,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _openSupportEmail(BuildContext context, WidgetRef ref) async {
    var isOpened = false;
    try {
      final uri = supportEmailUri(
        packageInfo: await ref.read(packageInfoProvider.future),
        device: await ref.read(deviceSummaryProvider.future),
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
}
