import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/context_route.dart';
import 'package:studio_chance/presentation/commons/extensions/social_provider_font.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/custom_app_bar.dart';
import 'package:studio_chance/presentation/commons/widgets/app_toast.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_caption.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/text_action_button.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_navigation_button.dart';
import 'package:studio_chance/presentation/commons/widgets/loading_overlay.dart';
import 'package:studio_chance/presentation/commons/widgets/safe_area_with_padding.dart';
import 'package:studio_chance/presentation/my_page/widgets/row_text_button.dart';
import 'package:studio_chance/presentation/providers/account_deletion_controller.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/sign_out_controller.dart';
import 'package:studio_chance/presentation/providers/social_account_controller.dart';
import 'package:studio_chance/router/router_path.dart';

/// 계정 화면 — 닉네임, 소셜 로그인 연동, 로그아웃, 계정 삭제.
///
/// 실패는 스스로 알리지 않는다. 뒤에 깔린 마이페이지가 알린다 (MyPageScreen의 리스너 주석)
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  /// 계정 삭제 화면을 열기 전 막는 점포를 확인하는 중 (중복 탭 방지)
  bool _isCheckingAccountDeletion = false;
  bool _showLoadingOverlay = false;
  Timer? _overlayTimer;

  @override
  void dispose() {
    _overlayTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nickname = ref.watch(
      currentUserProvider.select((user) => user.value?.nickname),
    );
    final signUpProvider = ref.watch(
      currentUserProvider.select((user) => user.value?.signUpProvider),
    );
    final linkedProviders = ref.watch(linkedProvidersProvider);
    final canUnlink = linkedProviders.length > 1;
    final unlinkCaption = linkedProviders.contains(signUpProvider)
        ? '가입할 때 사용한 계정은 해제할 수 없습니다'
        : canUnlink
        ? null
        : '하나만 연결되어 있으면 해제할 수 없습니다';
    final isChangingProvider = ref.watch(
      socialAccountControllerProvider.select((s) => s.isLoading),
    );
    final isSigningOut = ref.watch(
      signOutControllerProvider.select((s) => s.isLoading),
    );

    return Stack(
      children: [
        Scaffold(
          backgroundColor: context.systemGroupedBackground,
          appBar: const CustomAppBar(title: '계정'),
          body: SingleChildScrollView(
            child: SafeAreaWithPadding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 24,
                children: [
                  GroupedFormContainer(
                    children: [
                      TitleNavigationButton(
                        title: '닉네임',
                        content: nickname ?? '',
                        isChangeable: true,
                        onPressed: () => SCRoute.nickname.pushChild(context),
                      ),
                    ],
                  ),

                  GroupedFormContainer(
                    header: const GroupedFormCaption.header('소셜 로그인 연동'),
                    footer: unlinkCaption == null
                        ? null
                        : GroupedFormCaption.footer(unlinkCaption),
                    children: [
                      for (final provider in SocialProvider.values)
                        _SocialProviderRow(
                          provider: provider,
                          isLinked: linkedProviders.contains(provider),
                          isSignUpProvider: provider == signUpProvider,
                          onLink: () => _confirmLink(provider),
                          onUnlink: canUnlink
                              ? () => _confirmUnlink(provider, linkedProviders)
                              : null,
                        ),
                    ],
                  ),

                  GroupedFormContainer(
                    children: [
                      TextActionButton(
                        title: '로그아웃',
                        onPressed: () => showCustomAlertDialog(
                          context: context,
                          title: '로그아웃할까요?',
                          confirmText: '로그아웃',
                          isDestructive: true,
                          onConfirmAfterPop: () {
                            ref
                                .read(signOutControllerProvider.notifier)
                                .signOut();
                          },
                        ),
                      ),
                      TextActionButton(
                        title: '계정 삭제',
                        isDestructive: true,
                        onPressed: _isCheckingAccountDeletion
                            ? null
                            : _openAccountDeletion,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        LoadingOverlay(
          isLoading: _showLoadingOverlay || isChangingProvider || isSigningOut,
        ),
      ],
    );
  }

  /// 이메일을 가린 Apple 계정을 다른 소셜 계정과 묶으려면 사용자 동의가 필요하므로
  /// (Apple 정책) 무엇이 묶이는지 알리고 확인을 받는다
  void _confirmLink(SocialProvider provider) {
    final name = provider.displayName;

    showCustomAlertDialog(
      context: context,
      title: '$name 계정을 연결할까요?',
      content:
          '지금 계정에 $name 계정을 연동합니다.\n'
          '앞으로 $name 계정으로도 현재 계정에 로그인할 수 있습니다.',
      confirmText: '연결',
      onConfirmAfterPop: () async {
        final isLinked = await ref
            .read(socialAccountControllerProvider.notifier)
            .link(provider);
        if (isLinked && mounted) showAppToast(context, '$name 계정을 연결했습니다');
      },
    );
  }

  void _confirmUnlink(SocialProvider provider, List<SocialProvider> linked) {
    final name = provider.displayName;
    final remaining = linked
        .where((p) => p != provider)
        .map((p) => p.displayName)
        .join(', ');
    // Apple 토큰을 revoke하려면 Apple로도 인증해야 한다 (AuthUseCase.unlinkProvider)
    final appleNotice = provider == SocialProvider.apple
        ? '이어서 Apple 연결을 끊기 위해 Apple 인증이 필요합니다.\n'
        : '';

    showCustomAlertDialog(
      context: context,
      title: '$name 연결을 해제할까요?',
      content:
          '해제한 뒤에도 로그인할 수 있는지 확인하기 위해 $remaining 인증이 필요합니다.\n'
          '$appleNotice'
          '앞으로는 $remaining 계정으로 로그인해 주세요.',
      confirmText: '해제',
      isDestructive: true,
      onConfirmAfterPop: () async {
        final isUnlinked = await ref
            .read(socialAccountControllerProvider.notifier)
            .unlink(provider);
        if (isUnlinked && mounted) showAppToast(context, '$name 연결을 해제했습니다');
      },
    );
  }

  /// 막는 점포를 확인하고 계정 삭제 화면을 연다. 막는 점포가 없으면 그 화면이
  /// 계정 삭제 확인이 되고, 있으면 관리자 위임·점포 삭제로 안내한다
  Future<void> _openAccountDeletion() async {
    if (_isCheckingAccountDeletion) return;

    setState(() => _isCheckingAccountDeletion = true);
    _overlayTimer = Timer(const Duration(seconds: 1), () {
      if (mounted) setState(() => _showLoadingOverlay = true);
    });

    List<StoreRef>? stores;
    try {
      stores = await ref
          .read(accountDeletionControllerProvider.notifier)
          .findStoresBlockingDeletion();
    } finally {
      _overlayTimer?.cancel();
      _overlayTimer = null;
      if (mounted) {
        setState(() {
          _isCheckingAccountDeletion = false;
          _showLoadingOverlay = false;
        });
      }
    }

    if (stores == null || !mounted) return;
    if (!context.isInVisibleTab || !context.isCurrentScreen) return;
    unawaited(context.push(SCRoute.accountDeletion.fullPath, extra: stores));
  }
}

/// 소셜 계정 행. 연결되지 않았으면 '연결하기', 연결됐으면 '해제'를 보여준다.
/// 가입할 때 쓴 계정은 해제할 수 없어 버튼 대신 '가입한 계정'으로 표시한다
class _SocialProviderRow extends StatelessWidget {
  const _SocialProviderRow({
    required this.provider,
    required this.isLinked,
    required this.isSignUpProvider,
    required this.onLink,
    required this.onUnlink,
  });

  final SocialProvider provider;
  final bool isLinked;
  final bool isSignUpProvider;
  final VoidCallback onLink;

  /// null이면 해제할 수 없다 (하나 남은 로그인 방법)
  final VoidCallback? onUnlink;

  @override
  Widget build(BuildContext context) {
    final isLocked = isLinked && isSignUpProvider;

    return TitleNavigationButton(
      title: provider.displayName,
      titleStyle: provider.fontStyle,
      titleLeading: _ProviderLogo(provider),
      content: isLocked ? '가입한 계정' : null,
      contentColor: context.secondaryLabel,
      showChevron: false,
      trailing: isLocked
          ? null
          : isLinked
          ? RowTextButton(label: '해제', onPressed: onUnlink)
          : RowTextButton(label: '연결하기', onPressed: onLink),
    );
  }
}

class _ProviderLogo extends StatelessWidget {
  const _ProviderLogo(this.provider);

  final SocialProvider provider;

  @override
  Widget build(BuildContext context) {
    // 로고 파일은 로그인 버튼용이라 48로 그리면 가운데 20만 그림이고 나머지는 여백이다.
    // 여백이 제목을 밀지 않게 그림 크기만 자리를 차지하게 한다
    const imageSize = 48.0;
    const logoSize = 20.0;

    return SizedBox.square(
      dimension: logoSize,
      child: OverflowBox(
        maxWidth: imageSize,
        maxHeight: imageSize,
        child: switch (provider) {
          SocialProvider.google => Image.asset(
            'assets/images/logos/google_logo.png',
            width: imageSize,
            height: imageSize,
          ),
          SocialProvider.apple => SvgPicture.asset(
            'assets/images/logos/apple_logo.svg',
            width: imageSize,
            height: imageSize,
            colorFilter: ColorFilter.mode(context.label, BlendMode.srcIn),
          ),
        },
      ),
    );
  }
}
