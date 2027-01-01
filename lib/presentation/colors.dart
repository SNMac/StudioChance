import 'package:cupertino_ui/cupertino_ui.dart';

// ── 강조색 ───────────────────────────────────────────────────────────────────
// 화면에서는 이 상수 대신 `Theme.of(context).colorScheme`의 primary·onPrimary를 쓴다.
// 다크는 앱 아이콘의 문 색이다. 흰 배경에서는 대비가 낮아 라이트는 같은 색조를 진하게 했다
const Color accentColor = Color(0xFF017EB3);
const Color accentDarkColor = Color(0xFF27B8FE);
const Color onAccentColor = Color(0xFFFFFFFF);
const Color onAccentDarkColor = appIconBackgroundColor;

// 강조색의 15%. 강조색을 바꾸면 함께 바꾼다
const Color accentContainerColor = Color(0x26017EB3);
const Color accentContainerDarkColor = Color(0x2627B8FE);

/// 앱 아이콘과 스플래시의 배경색.
/// Android `colors.xml`의 `app_icon_background`, iOS `LaunchScreen.storyboard`와
/// `AppIcon*.icon`, 로그인 화면의 `app_icon.svg`와 웹 문서의 `public/icon.svg`에도 같은 값이 있다
const Color appIconBackgroundColor = Color(0xFF2B3139);

// ── 예약 플랫폼 ──────────────────────────────────────────────────────────────
// 각 서비스의 로고에 맞춘 색
const CupertinoDynamicColor naverColor = CupertinoDynamicColor.withBrightness(
  color: Color(0xFF03A94D),
  darkColor: Color(0xFF05AC4F),
);

/// 로고의 보라는 [yanoljaColor]와 구분되지 않아 함께 쓰인 노랑을 쓴다
const Color spaceCloudColor = Color(0xFFFFC700);
const Color yanoljaColor = Color(0xFF4154FF);

// ── 모달 ─────────────────────────────────────────────────────────────────────
const Color modalGrabberColor = Color(0xFFB5B5BB);
const Color modalGrabberDarkColor = Color(0xFF585858);
const Color modalBarrierColor = Color(0x33000000);

/// 토스트 캡슐 — 다크 모드에서는 배경보다 밝은 회색으로 띄운다
const Color toastBackgroundColor = Color(0xE6323232);
const Color toastBackgroundDarkColor = Color(0xE6595959);
const Color toastTextColor = Color(0xFFFFFFFF);

const googleSignInBackgroundColor = Color(0xFFFFFFFF);
const googleSignInBackgroundDarkColor = Color(0xFF131314);
const googleSignInBorderColor = Color(0xFF747775);
const googleSignInBorderDarkColor = Color(0xFF8E918F);
const googleSignInTextColor = Color(0xFF1F1F1F);
const googleSignInTextDarkColor = Color(0xFFE3E3E3);

const appleSignInBackgroundColor = Color(0xFF000000);
const appleSignInBackgroundDarkColor = Color(0xFFFFFFFF);
const appleSignInTextColor = Color(0xFFFFFFFF);
const appleSignInTextDarkColor = Color(0xFF000000);
