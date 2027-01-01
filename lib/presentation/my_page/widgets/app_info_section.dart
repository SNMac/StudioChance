import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/constants/app_constants.dart';
import 'package:studio_chance/presentation/commons/open_link.dart';
import 'package:studio_chance/presentation/commons/support_email.dart';
import 'package:studio_chance/presentation/commons/widgets/app_toast.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_navigation_button.dart';
import 'package:studio_chance/presentation/providers/app_info_provider.dart';
import 'package:studio_chance/router/router_path.dart';

/// 마이페이지 하단 — 문의·리뷰 카드와 버전·개인정보·약관·라이선스 카드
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
              onPressed: () => openSupportEmail(context, ref),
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
              title: '개인정보 처리방침',
              onPressed: () => openLink(context, privacyPolicyUrl),
            ),
            TitleNavigationButton(
              title: '이용약관',
              onPressed: () => openLink(context, termsUrl),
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
}
