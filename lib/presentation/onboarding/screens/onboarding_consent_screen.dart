import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/constants/app_constants.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/presentation/commons/consent_notice/consent_notice.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/context_route.dart';
import 'package:studio_chance/presentation/commons/open_link.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/app_bar_action_button.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/app_bar_back_button.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/custom_app_bar.dart';
import 'package:studio_chance/presentation/commons/widgets/app_text.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/error_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_caption.dart';
import 'package:studio_chance/presentation/commons/widgets/loading_overlay.dart';
import 'package:studio_chance/presentation/commons/widgets/safe_area_with_padding.dart';
import 'package:studio_chance/presentation/commons/widgets/text_link.dart';
import 'package:studio_chance/presentation/onboarding/widgets/consent_check_row.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/consent_controller.dart';
import 'package:studio_chance/presentation/providers/sign_out_controller.dart';
import 'package:studio_chance/router/router_path.dart';

/// 이용약관과 사용 데이터 수집 동의를 받는 화면 (ADR-0010, ADR-0011)
///
/// - 가입: 첫 화면으로 열어 닉네임을 정하기 전에 모두 묻는다. 이용약관에 동의해야 넘어간다
/// - 다시 동의받기: 가입한 뒤 약관이나 안내문이 바뀌면 라우터가 연다. 바뀐 것만 묻고, 저장하면
///   사용자 정보를 다시 읽어 라우터가 홈으로 보낸다
class OnboardingConsentScreen extends ConsumerStatefulWidget {
  const OnboardingConsentScreen({super.key});

  @override
  ConsumerState<OnboardingConsentScreen> createState() =>
      _OnboardingConsentScreenState();
}

class _OnboardingConsentScreenState
    extends ConsumerState<OnboardingConsentScreen> {
  /// 가입한 뒤 다시 동의받는 중인지
  late final bool _isRenewal;
  late final String _guide;

  /// 이 화면에서 묻는 동의와 체크 여부. 가입을 중단했다가 다시 들어왔으면 전에 한 동의가 체크되어 있다
  late final Map<ConsentType, bool> _agreements;

  /// 가입 중에 이 화면에서 저장한 값. 닉네임 설정에서 돌아와 바꾸지 않았으면 다시 저장하지 않는다.
  /// 저장에 실패하면 null이다 — 서버에는 저장되고 응답만 끊겼을 수 있어 다음에 반드시 다시 저장한다
  Map<ConsentType, bool>? _saved;

  /// 다시 동의받는 중에 사용자 정보를 읽지 못했는지. 다시 저장하면 풀린다
  ///
  /// 읽지 못하면 Riverpod이 수십 초 동안 자동으로 재시도하고, 그동안 로딩 상태가 이어진다.
  /// 처음 실패했을 때 한 번만 알리고, 재시도하는 동안 화면을 막지 않는다
  late bool _hasFailedToReload;

  @override
  void initState() {
    super.initState();
    final currentUser = ref.read(currentUserProvider);
    _hasFailedToReload = currentUser.hasError;
    final user = currentUser.value;
    _isRenewal = user != null && !user.isNewUser;
    final types = _isRenewal
        ? user!.consentsToRenew
        : {ConsentType.terms, ConsentType.usageData};
    _agreements = {
      for (final type in types) type: user?.hasAgreedTo(type) ?? false,
    };
    _guide = _guideFor(user);
  }

  String _guideFor(User? user) {
    if (!_asksTerms) return '사용 데이터 안내가 바뀌었습니다';
    final hasAgreedBefore =
        user?.agreedNoticeVersions.containsKey(ConsentType.terms) ?? false;
    if (!_isRenewal || !hasAgreedBefore) return '약관에 동의해 주세요';
    return _agreements.length > 1 ? '이용약관과 사용 데이터 안내가 바뀌었습니다' : '이용약관이 바뀌었습니다';
  }

  bool get _asksTerms => _agreements.containsKey(ConsentType.terms);

  /// 필수 항목인 이용약관에 동의했는지. 묻지 않으면 이미 동의한 것이다
  bool get _canProceed => _agreements[ConsentType.terms] ?? true;

  void _check(Iterable<ConsentType> types, bool isChecked) => setState(() {
    for (final type in types) {
      _agreements[type] = isChecked;
    }
  });

  Future<void> _handleNext() async {
    final agreements = Map.of(_agreements);
    final controller = ref.read(consentControllerProvider.notifier);
    if (_isRenewal) {
      setState(() => _hasFailedToReload = false);
      await controller.save(agreements);
      return;
    }

    if (!mapEquals(agreements, _saved)) {
      _saved = null;
      final isSaved = await controller.saveDuringSignUp(agreements);
      if (!isSaved || !mounted) return;
      _saved = agreements;
      if (!context.isCurrentScreen) return;
    }
    context.push(SCRoute.onboardingNickname.fullPath);
  }

  void _handleReload(AsyncValue<User?>? previous, AsyncValue<User?> next) {
    // 다시 읽기 시작할 때는 이전 오류가 그대로 남아 있다
    final isNewError = next.hasError && !identical(next.error, previous?.error);
    if (!isNewError || _hasFailedToReload) return;
    setState(() => _hasFailedToReload = true);
    showErrorDialog(context, next.error!);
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
    // 저장한 뒤 사용자 정보를 다 읽어야 라우터가 홈으로 보낸다
    final isReloading =
        _isRenewal &&
        !_hasFailedToReload &&
        ref.watch(currentUserProvider.select((user) => user.isLoading));
    final isWorking = isSaving || isSigningOut || isReloading;
    for (final provider in [
      consentControllerProvider,
      signOutControllerProvider,
    ]) {
      ref.listen(provider, (_, next) {
        if (next.isLoading) return;
        next.whenOrNull(error: (e, _) => showErrorDialog(context, e));
      });
    }
    if (_isRenewal) ref.listen(currentUserProvider, _handleReload);

    return PopScope(
      canPop: _isRenewal,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !isWorking) _confirmSignOut();
      },
      // 저장하는 동안 로그아웃하면 로그인하지 않은 채 수집이 켜지므로 화면 전체를 막는다
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: context.systemBackground,
            appBar: CustomAppBar(
              title: _asksTerms ? '약관 동의' : '사용 데이터 수집',
              leading: _isRenewal
                  ? null
                  : AppBarNaviBackButton(onPressed: _confirmSignOut),
              actions: [
                AppBarActionButton(
                  label: _isRenewal ? '완료' : '다음',
                  onPressed: _canProceed ? _handleNext : null,
                ),
              ],
            ),
            body: SingleChildScrollView(
              child: SafeAreaWithPadding(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppText(
                      _guide,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    ..._buildItems(),
                    const SizedBox(height: 4),
                    _buildLink(
                      '개인정보 처리방침',
                      () => openLink(context, privacyPolicyUrl),
                    ),
                    if (_isRenewal && _asksTerms) ..._buildRefusalGuide(),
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

  List<Widget> _buildItems() => [
    if (_agreements.length > 1) ...[
      DecoratedBox(
        decoration: BoxDecoration(
          color: context.tertiarySystemFill,
          borderRadius: BorderRadius.circular(formBorderRadius),
        ),
        child: ConsentCheckRow(
          label: '전체 동의 (선택 항목 포함)',
          isChecked: _agreements.values.every((isChecked) => isChecked),
          onChanged: (value) => _check(_agreements.keys.toList(), value),
        ),
      ),
      const SizedBox(height: 8),
    ],
    if (_agreements[ConsentType.terms] case final isChecked?)
      ConsentCheckRow(
        label: '(필수) 이용약관',
        isChecked: isChecked,
        onChanged: (value) => _check([ConsentType.terms], value),
        detail: (
          label: '이용약관 보기',
          onPressed: () => openLink(context, termsUrl),
        ),
      ),
    if (_agreements[ConsentType.usageData] case final isChecked?) ...[
      ConsentCheckRow(
        label: '(선택) 사용 데이터 수집',
        isChecked: isChecked,
        onChanged: (value) => _check([ConsentType.usageData], value),
        detail: (
          label: '사용 데이터 수집 안내 보기',
          onPressed: () => SCRoute.usageDataNotice.pushChild(context),
        ),
      ),
      GroupedFormCaption.footer(
        '${usageDataNotice.summary} '
        '동의하지 않아도 모든 기능을 쓸 수 있으며, 마이페이지의 개인정보 설정에서 '
        '동의 여부를 변경할 수 있습니다.',
      ),
    ],
  ];

  /// 약관에 동의하지 않는 사람이 나갈 길. 관리자는 점포를 위임하거나 삭제해야 계정을 삭제할 수
  /// 있으므로, 여기에 버튼을 두지 않고 모두 할 수 있는 마이페이지로 보낸다
  List<Widget> _buildRefusalGuide() => [
    const SizedBox(height: 12),
    Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: horizontalPadding,
      ),
      child: AppText(
        '동의하지 않으면 로그아웃하거나 계정을 삭제할 수 있습니다.',
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: context.secondaryLabel),
      ),
    ),
    _buildLink('계정 화면으로 이동', () => context.go(SCRoute.account.fullPath)),
  ];

  Widget _buildLink(String label, VoidCallback onPressed) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
      child: TextLink(label: label, onPressed: onPressed),
    ),
  );
}
