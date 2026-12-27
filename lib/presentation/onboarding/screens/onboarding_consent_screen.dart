import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/app_bar_action_button.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/app_bar_back_button.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/custom_app_bar.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/error_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_caption.dart';
import 'package:studio_chance/presentation/commons/widgets/loading_overlay.dart';
import 'package:studio_chance/presentation/commons/widgets/safe_area_with_padding.dart';
import 'package:studio_chance/presentation/onboarding/widgets/consent_check_row.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/consent_controller.dart';
import 'package:studio_chance/presentation/providers/sign_out_controller.dart';
import 'package:studio_chance/router/router_path.dart';

/// 가입의 첫 화면. 닉네임을 정하기 전에 사용 데이터 수집 동의를 받는다 (ADR-0010)
///
/// 선택 항목이라 동의하지 않아도 넘어간다.
class OnboardingConsentScreen extends ConsumerStatefulWidget {
  const OnboardingConsentScreen({super.key});

  @override
  ConsumerState<OnboardingConsentScreen> createState() =>
      _OnboardingConsentScreenState();
}

class _OnboardingConsentScreenState
    extends ConsumerState<OnboardingConsentScreen> {
  static const _type = ConsentType.usageData;

  late bool _isAgreed;

  /// 계정에 저장된 동의. 가입을 중단했다가 다시 들어왔으면 전에 한 동의가 남아 있다.
  /// 저장에 실패하면 null이다 — 서버에는 저장되고 응답만 끊겼을 수 있어 다음에 반드시 다시 저장한다
  late bool? _isSavedAsAgreed;

  @override
  void initState() {
    super.initState();
    _isAgreed =
        ref.read(currentUserProvider).value?.hasAgreedTo(_type) ?? false;
    _isSavedAsAgreed = _isAgreed;
  }

  Future<void> _handleNext() async {
    if (_isAgreed != _isSavedAsAgreed) {
      final isAgreed = _isAgreed;
      _isSavedAsAgreed = null;
      final isSaved = await ref
          .read(consentControllerProvider.notifier)
          .saveDuringSignUp(_type, isAgreed: isAgreed);
      if (!isSaved || !mounted) return;
      _isSavedAsAgreed = isAgreed;
    }
    context.push(SCRoute.onboardingNickname.fullPath);
  }

  void _confirmSignOut() => showCustomAlertDialog(
    context: context,
    title: '로그인 화면으로 돌아갈까요?',
    onConfirmAfterPop: () =>
        ref.read(signOutControllerProvider.notifier).signOut(),
  );

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(
      consentControllerProvider.select((s) => s.isLoading),
    );
    final isSigningOut = ref.watch(
      signOutControllerProvider.select((s) => s.isLoading),
    );
    final isWorking = isSaving || isSigningOut;
    for (final provider in [
      consentControllerProvider,
      signOutControllerProvider,
    ]) {
      ref.listen(provider, (_, next) {
        next.whenOrNull(error: (e, _) => showErrorDialog(context, e));
      });
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !isWorking) _confirmSignOut();
      },
      // 저장하는 동안 로그아웃하면 로그인하지 않은 채 수집이 켜지므로 화면 전체를 막는다
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: context.systemBackground,
            appBar: CustomAppBar(
              title: '사용 데이터 수집',
              leading: AppBarNaviBackButton(onPressed: _confirmSignOut),
              actions: [
                AppBarActionButton(label: '다음', onPressed: _handleNext),
              ],
            ),
            body: SingleChildScrollView(
              child: SafeAreaWithPadding(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '사용 데이터를 수집해도 될까요?',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    ConsentCheckRow(
                      label: '(선택) 사용 데이터 수집',
                      isChecked: _isAgreed,
                      onChanged: (value) => setState(() => _isAgreed = value),
                    ),
                    const GroupedFormCaption.footer(
                      '앱을 개선하기 위해 사용 데이터를 Google(Firebase)로 보냅니다. '
                      '동의하지 않아도 가입할 수 있으며, 마이페이지의 개인정보 설정에서 '
                      '동의 여부를 변경할 수 있습니다.',
                    ),
                  ],
                ),
              ),
            ),
          ),
          LoadingOverlay(isLoading: isWorking),
        ],
      ),
    );
  }
}
