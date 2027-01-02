import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

extension ContextIcons on BuildContext {
  /// 플랫폼에 맞는 공유 아이콘. `Icons.adaptive.share`는 iOS에서 함께 쓰는 [CupertinoIcons]보다
  /// 선이 굵다
  IconData get shareIcon => switch (Theme.of(this).platform) {
    TargetPlatform.iOS || TargetPlatform.macOS => CupertinoIcons.share,
    _ => Icons.share,
  };
}
