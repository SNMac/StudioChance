import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/presentation/commons/consent_notice/consent_notice.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/custom_app_bar.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_caption.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_navigation_button.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_switch_button.dart';
import 'package:studio_chance/presentation/commons/widgets/safe_area_with_padding.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/consent_controller.dart';
import 'package:studio_chance/router/router_path.dart';

/// 개인정보 설정 — 스크린샷 전송과 사용 데이터 수집에 동의하거나 철회한다 (ADR-0010)
///
/// 저장 실패는 뒤에 깔린 마이페이지가 알린다.
class PrivacySettingsScreen extends ConsumerStatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  ConsumerState<PrivacySettingsScreen> createState() =>
      _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends ConsumerState<PrivacySettingsScreen> {
  /// 이 화면에서 바꾼 값. 저장과 사용자 정보 갱신을 기다리지 않고 토글에 바로 보여준다.
  /// 갱신되면 비운다 — 남겨 두면 그 뒤 다른 기기에서 바꾼 동의가 보이지 않는다
  final _changed = <ConsentType, bool>{};

  Future<void> _change(ConsentType type, bool isAgreed) async {
    if (ref.read(consentControllerProvider).isLoading) return;

    setState(() => _changed[type] = isAgreed);
    final isSaved = await ref.read(consentControllerProvider.notifier).save({
      type: isAgreed,
    });
    if (!isSaved && mounted) setState(() => _changed[type] = !isAgreed);
  }

  Widget _buildSwitch(ConsentType type, {required String title}) {
    final isSavedAsAgreed = ref.watch(
      currentUserProvider.select(
        (user) => user.value?.hasAgreedTo(type) ?? false,
      ),
    );
    return TitleSwitchButton(
      title: title,
      value: _changed[type] ?? isSavedAsAgreed,
      onChanged: (value) => _change(type, value),
    );
  }

  Widget _buildNoticeButton(SCRoute notice) => TitleNavigationButton(
    title: '자세히 보기',
    onPressed: () => notice.pushChild(context),
  );

  @override
  Widget build(BuildContext context) {
    ref.listen(currentUserProvider, (_, user) {
      // 다시 읽지 못했으면 값은 저장하기 전의 것이다
      if (user.isLoading || user.hasError || !user.hasValue) return;
      // 저장하는 동안 온 것은 저장하기 전의 값일 수 있다
      if (ref.read(consentControllerProvider).isLoading) return;
      setState(_changed.clear);
    });

    return Scaffold(
      backgroundColor: context.systemGroupedBackground,
      appBar: const CustomAppBar(title: '개인정보 설정'),
      body: SingleChildScrollView(
        child: SafeAreaWithPadding(
          padding: const EdgeInsetsDirectional.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 24,
            children: [
              GroupedFormContainer(
                footer: GroupedFormCaption.footer(screenshotNotice.summary),
                children: [
                  _buildSwitch(ConsentType.screenshot, title: 'AI 스크린샷 자동 입력'),
                  _buildNoticeButton(SCRoute.screenshotNotice),
                ],
              ),
              GroupedFormContainer(
                footer: GroupedFormCaption.footer(usageDataNotice.summary),
                children: [
                  _buildSwitch(ConsentType.usageData, title: '사용 데이터 수집'),
                  _buildNoticeButton(SCRoute.usageDataNotice),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
