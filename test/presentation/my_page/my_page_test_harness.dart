import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:studio_chance/common/enums/social_provider.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/use_cases/auth_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/user_use_case_provider.dart';
import 'package:studio_chance/presentation/commons/store_input/screens/store_form_screen.dart';
import 'package:studio_chance/presentation/commons/widgets/app_toast.dart';
import 'package:studio_chance/presentation/home/widgets/home_tab_bar.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/app_info_provider.dart';
import 'package:studio_chance/presentation/providers/server_clock_offset_provider.dart';
import 'package:studio_chance/router/app_router.dart';
import 'package:studio_chance/router/router_path.dart';

import '../../helpers/mocks.dart';

/// 마이페이지 위젯 테스트 하네스 — 실제 마이페이지 라우트([myPageRoute])로 화면을 이동한다.
///
/// HomeTabBar가 GoRouterState를 읽고 다이얼로그 확인 버튼이 context.pop()을 쓰므로
/// GoRouter가 필요하다. 앱처럼 [tabsRoute]로 홈과 묶는다. 홈과 점포 수정 화면은 무거워서 간단한 화면으로 바꾼다.
class MyPageHarness {
  MyPageHarness({required this._user, this._initialLocation = '/my-page'}) {
    when(() => authUseCase.getLinkedProviders())
        .thenAnswer((_) => linkedProviders);
  }

  final storeUseCase = MockStoreUseCase();
  final userUseCase = MockUserUseCase();
  final authUseCase = MockAuthUseCase();
  final consentUseCase = MockConsentUseCase();

  /// 연동된 소셜 계정. 바꾸면 다음에 다시 읽을 때 반영된다
  List<SocialProvider> linkedProviders = [SocialProvider.google];

  User _user;
  final String _initialLocation;

  /// 다음에 currentUserProvider를 다시 읽을 때 돌려줄 사용자 (위임·나가기 뒤 상태)
  set user(User user) => _user = user;

  /// 정하면 currentUserProvider를 다시 읽을 때 이 오류로 실패한다
  Exception? userError;

  late final router = GoRouter(
    initialLocation: _initialLocation,
    routes: [
      tabsRoute([
        GoRoute(
          path: SCRoute.home.path,
          builder: (_, _) => const Scaffold(
            body: Text('홈 화면'),
            bottomNavigationBar: HomeTabBar(),
          ),
        ),
        myPageRoute(),
      ]),
      GoRoute(
        path: SCRoute.storeEdit.path,
        builder: (_, state) => Scaffold(
          body: Text('수정 화면: ${(state.extra! as StoreEditArgs).store.address}'),
        ),
      ),
    ],
  );

  Widget build({List<Override> overrides = const []}) {
    return ProviderScope(
      overrides: [
        ...overrides,
        currentUserProvider.overrideWith((ref) async {
          if (userError case final error?) throw error;
          return _user;
        }),
        storeUseCaseProvider.overrideWith((ref) => storeUseCase),
        userUseCaseProvider.overrideWith((ref) => userUseCase),
        authUseCaseProvider.overrideWith((ref) => authUseCase),
        consentUseCaseProvider.overrideWith((ref) => consentUseCase),
        // 삭제 예정 점포의 남은 기간 표시가 서버 시각을 구한다 (기기 시계와 같다고 둔다)
        serverClockOffsetProvider.overrideWith((ref) async => Duration.zero),
        packageInfoProvider.overrideWith(
          (ref) async => PackageInfo(
            appName: '테스트 앱',
            packageName: 'com.example.test',
            version: '1.2.3',
            buildNumber: '45',
          ),
        ),
        deviceSummaryProvider.overrideWith(
          (ref) async => (os: 'iOS 27.3', model: 'iPhone Air'),
        ),
        installationIdProvider.overrideWith((ref) async => 'fid-123'),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => ToastHost(child: child!),
      ),
    );
  }
}
