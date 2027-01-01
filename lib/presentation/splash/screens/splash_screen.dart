import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:logger/logger.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/colors.dart';
import 'package:studio_chance/presentation/commons/status_bar_style.dart';
import 'package:studio_chance/presentation/commons/widgets/load_failure.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

/// OS 실행 화면에 이어서 보이는 화면. 배경과 로고의 크기·위치를 OS 실행 화면과 똑같이 맞춘다
///
/// 사용자 정보를 읽어야 다음 화면으로 넘어간다. 읽지 못하면 로고 아래에 알리고, 뒤에서 이어지는
/// 자동 재시도(수십 초 뒤 멈춘다)를 기다리지 않고 직접 다시 시도할 수 있게 한다
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  static const _logo = SvgAssetLoader('assets/images/logos/app_logo.svg');

  /// '다시 시도'를 누르고 결과를 기다리는 중인지
  bool _isRetrying = false;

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

  void _retry() {
    setState(() => _isRetrying = true);
    ref.invalidate(currentUserProvider);
  }

  @override
  Widget build(BuildContext context) {
    final hasFailed = ref.watch(
      currentUserProvider.select((user) => user.hasError),
    );
    ref.listen(currentUserProvider, (previous, next) {
      // 다시 읽는 동안에는 이전 오류가 그대로 남아 있다
      if (!_isRetrying || identical(next.error, previous?.error)) return;
      setState(() => _isRetrying = false);
    });

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyleOn(Brightness.dark),
      child: Scaffold(
        backgroundColor: appIconBackgroundColor,
        body: Center(
          child: Column(
            children: [
              const Spacer(),
              const SvgPicture(_logo, width: 120, height: 120),
              // 위의 Spacer와 높이가 같아 안내가 생겨도 로고가 움직이지 않는다
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(top: 32),
                  child: _isRetrying || hasFailed ? _buildFailure() : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 배경이 항상 어두우므로 라이트 모드에서도 다크 모드의 색을 쓴다
  Widget _buildFailure() {
    final theme = Theme.of(context);

    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          brightness: Brightness.dark,
          primary: accentDarkColor,
        ),
        textTheme: theme.textTheme.apply(
          bodyColor: CupertinoColors.label.darkColor,
        ),
      ),
      // 안쪽 Theme는 바깥의 CupertinoTheme를 바꾸지 못한다. context.secondaryLabel 등이 이것을 본다
      child: CupertinoTheme(
        data: const CupertinoThemeData(brightness: Brightness.dark),
        child: Align(
          alignment: Alignment.topCenter,
          child: _isRetrying
              ? const CircularProgressIndicator.adaptive()
              : LoadFailure(title: '사용자 정보를 불러오지 못했습니다', onRetry: _retry),
        ),
      ),
    );
  }
}
