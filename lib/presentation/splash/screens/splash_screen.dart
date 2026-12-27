import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:logger/logger.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/colors.dart';
import 'package:studio_chance/presentation/commons/status_bar_style.dart';

/// OS 실행 화면에 이어서 보이는 화면. 배경과 로고 크기를 OS 실행 화면과 똑같이 맞춘다
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const _logo = SvgAssetLoader('assets/images/logos/app_logo.svg');

  @override
  void initState() {
    super.initState();
    unawaited(_holdFirstFrameUntilLogoReady());
  }

  /// OS 실행 화면은 앱의 첫 프레임이 나올 때 걷힌다. SVG는 뒤늦게 그려지므로 기다리지 않으면
  /// 로고가 사라졌다가 다시 나타난다. 디버그 빌드는 SVG를 바로 해석해 이 문제가 보이지 않는다
  Future<void> _holdFirstFrameUntilLogoReady() async {
    final binding = RendererBinding.instance..deferFirstFrame();
    try {
      await _logo.loadBytes(null);
    } catch (e) {
      // 로고를 읽지 못해도 앱은 켜져야 한다
      Logger().w('스플래시 로고를 읽지 못함 (무시)', error: e);
    } finally {
      binding.allowFirstFrame();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyleOn(Brightness.dark),
      child: const Scaffold(
        backgroundColor: appIconBackgroundColor,
        body: Center(child: SvgPicture(_logo, width: 120, height: 120)),
      ),
    );
  }
}
