import 'package:flutter/services.dart';

/// 배경 밝기에 맞춰 상태 표시줄 글자가 보이게 하는 값
///
/// iOS는 배경의 밝기를, Android는 글자의 밝기를 받아 서로 반대다
SystemUiOverlayStyle statusBarStyleOn(Brightness background) =>
    SystemUiOverlayStyle(
      statusBarBrightness: background,
      statusBarIconBrightness: background == Brightness.dark
          ? Brightness.light
          : Brightness.dark,
    );
