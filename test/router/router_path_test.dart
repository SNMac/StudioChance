import 'package:flutter_test/flutter_test.dart';

import 'package:studio_chance/router/router_path.dart';

void main() {
  test('최상위·온보딩·마이페이지 화면의 절대 경로', () {
    const fullPaths = {
      SCRoute.splash: '/splash',
      SCRoute.signIn: '/sign-in',
      SCRoute.home: '/home',
      SCRoute.stats: '/stats',
      SCRoute.myPage: '/my-page',
      SCRoute.storeEdit: '/store-edit',
      SCRoute.onboardingConsent: '/onboarding/consent',
      SCRoute.onboardingNickname: '/onboarding/nickname',
      SCRoute.account: '/my-page/account',
      SCRoute.accountDeletion: '/my-page/account/account-deletion',
      SCRoute.privacySettings: '/my-page/privacy-settings',
    };

    for (final route in SCRoute.values) {
      final expected = fullPaths[route];
      expect(
        () => route.fullPath,
        expected == null ? throwsUnsupportedError : returnsNormally,
        reason: route.name,
      );
      if (expected != null) expect(route.fullPath, expected);
    }
  });
}
