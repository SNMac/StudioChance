import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/enums/social_provider.dart';

/// 제공자 이름을 쓰는 글꼴. 로그인 버튼과 계정 화면이 함께 쓴다
extension SocialProviderFont on SocialProvider {
  TextStyle get fontStyle => TextStyle(
    fontFamily: switch (this) {
      SocialProvider.google => 'GoogleSans',
      // iOS 시스템 글꼴(SF Pro). Apple 약관상 Android 앱에는 넣을 수 없어
      // Android에서는 Pretendard로 나온다
      SocialProvider.apple => 'CupertinoSystemText',
    },
    // Google Sans에는 한글이 없다
    fontFamilyFallback: const ['Pretendard'],
  );
}
