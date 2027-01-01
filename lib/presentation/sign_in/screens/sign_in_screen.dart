import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/common/exceptions/app_exception.dart';
import 'package:studio_chance/common/exceptions/auth_exceptions.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/constants/app_constants.dart';
import 'package:studio_chance/presentation/colors.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/social_provider_font.dart';
import 'package:studio_chance/presentation/commons/open_link.dart';
import 'package:studio_chance/presentation/commons/support_email.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/error_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/text_link.dart';
import 'package:studio_chance/presentation/sign_in/controllers/sign_in_controller.dart';
import 'package:studio_chance/presentation/sign_in/widgets/social_sign_in_button.dart';

class SignInScreen extends ConsumerWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    final isLoading = ref.watch(
      signInControllerProvider.select((s) => s.isLoading),
    );

    final isDarkMode =
        MediaQuery.of(context).platformBrightness == Brightness.dark;

    // 로그인하지 못하면 마이페이지의 '문의하기'를 쓸 수 없고 실패가 Crashlytics에도 남지 않아,
    // 오류 코드가 담긴 메일을 여기서 보내게 한다
    void showSignInError(Object error) {
      if (error is AuthNetworkException || error is UserNetworkException) {
        showErrorDialog(context, error);
        return;
      }
      showCustomAlertDialog(
        context: context,
        title: error is AppException ? error.title : '에러가 발생했습니다',
        content: error is AppException ? error.content : '개발자에게 문의해 주세요.',
        cancelText: '닫기',
        confirmText: '문의하기',
        onConfirmAfterPop: () => openSupportEmail(context, ref, error: error),
      );
    }

    void onGoogleButtonTapped() {
      ref.read(signInControllerProvider.notifier).signInWithGoogle();
    }

    void onAppleButtonTapped() {
      ref.read(signInControllerProvider.notifier).signInWithApple();
    }

    ref.listen(signInControllerProvider, (_, next) {
      next.whenOrNull(error: (error, _) => showSignInError(error));
    });

    return Scaffold(
      backgroundColor: context.systemBackground,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(flex: 2),

            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 16,
              children: [
                SvgPicture.asset(
                  'assets/images/logos/app_icon.svg',
                  width: 120,
                  height: 120,
                ),
                Text(
                  appName,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineLarge,
                ),
              ],
            ),

            const Spacer(flex: 2),

            Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  if (isLoading)
                    const SizedBox(
                      height: 108,
                      child: Center(
                        child: CircularProgressIndicator.adaptive(),
                      ),
                    )
                  else ...[
                    // Google 로그인 버튼
                    SocialSignInButton(
                      onPressed: onGoogleButtonTapped,
                      // 공식 로고의 원뿔형 그라데이션을 flutter_svg가 그리지 못해 PNG를 쓴다
                      logo: Image.asset(
                        'assets/images/logos/google_logo.png',
                        width: 48,
                        height: 48,
                      ),
                      label: 'Google로 로그인',
                      fontStyle: SocialProvider.google.fontStyle,
                      backgroundColor: isDarkMode
                          ? googleSignInBackgroundDarkColor
                          : googleSignInBackgroundColor,
                      textColor: isDarkMode
                          ? googleSignInTextDarkColor
                          : googleSignInTextColor,
                      borderColor: isDarkMode
                          ? googleSignInBorderDarkColor
                          : googleSignInBorderColor,
                    ),

                    // Apple 로그인 버튼
                    SocialSignInButton(
                      onPressed: onAppleButtonTapped,
                      logo: SvgPicture.asset(
                        'assets/images/logos/apple_logo.svg',
                        width: 48,
                        height: 48,
                        colorFilter: ColorFilter.mode(
                          isDarkMode
                              ? appleSignInTextDarkColor
                              : appleSignInTextColor,
                          BlendMode.srcIn,
                        ),
                      ),
                      label: 'Apple로 로그인',
                      fontStyle: SocialProvider.apple.fontStyle,
                      backgroundColor: isDarkMode
                          ? appleSignInBackgroundDarkColor
                          : appleSignInBackgroundColor,
                      textColor: isDarkMode
                          ? appleSignInTextDarkColor
                          : appleSignInTextColor,
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 24),
            for (final (label, url) in [
              ('개인정보 처리방침', privacyPolicyUrl),
              ('이용약관', termsUrl),
            ])
              TextLink(
                label: label,
                // 로그인 버튼보다 눈에 띄지 않게 강조색 대신 밑줄로 링크임을 알린다
                color: context.secondaryLabel,
                isUnderlined: true,
                verticalPadding: 4,
                onPressed: () => openLink(context, url),
              ),

            const Spacer(flex: 1),
          ],
        ),
      ),
    );
  }
}
