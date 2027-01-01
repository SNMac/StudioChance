import 'package:material_ui/material_ui.dart';

extension ScrollControllerExtension on ScrollController {
  /// 방금 추가한 항목이 그려진 뒤 그쪽으로 스크롤한다.
  /// [toBottom]이 false면 맨 아래 대신 조금만 내린다 (복사본은 원본 바로 아래에 들어간다)
  void scrollAfterBuild({bool toBottom = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!hasClients) return;
      final target = toBottom
          ? position.maxScrollExtent
          : (offset + 300).clamp(0.0, position.maxScrollExtent);
      animateTo(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }
}
