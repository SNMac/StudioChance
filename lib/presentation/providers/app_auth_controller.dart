import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:studio_chance/common/utils/crash_context.dart';
import 'package:studio_chance/domain/entities/user.dart';

import 'package:studio_chance/domain/use_cases/auth_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/auth_provider.dart';
import 'package:studio_chance/presentation/providers/server_clock_offset_provider.dart';

part 'app_auth_controller.g.dart';

/// 사용자 정보 로딩이 서버 시각을 기다리는 최대 시간 ([currentUser])
const _serverClockTimeout = Duration(seconds: 3);

/// 앱의 전체 상태 정의
/// - `unauthenticated`: 비로그인
/// - `onboarding`: 로그인) 신규 사용자 or 온보딩 미완수 사용자
/// - `consentRequired`: 로그인) 바뀐 이용약관이나 안내문에 다시 답해야 하는 기존 사용자 (ADR-0011)
/// - `authenticated`: 로그인) 기존 사용자
/// - `error`: 에러 발생
enum AppStatus {
  unauthenticated,
  onboarding,
  consentRequired,
  authenticated,
  error,
}

/// 로그인한 사용자의 정보. 로그인하지 않았으면 null이다
///
/// 화면에서는 `asData`가 아니라 `value`로 읽는다. 다시 읽지 못하면 오류가 되어 `asData`는 null이지만
/// `value`에는 마지막으로 읽은 정보가 남는다. Provider에서 기다릴 때는 [watchLatestUser]를 쓴다
@Riverpod(keepAlive: true)
Future<User?> currentUser(Ref ref) async {
  final authInfo = await ref.watch(authStateChangesProvider.future);

  if (authInfo == null) return null;

  final authUseCase = ref.watch(authUseCaseProvider);
  final result = await authUseCase.fetchOrCreateUser(authInfo);
  final user = result.fold((error) => throw error, (user) => user);

  // 기한이 지난 삭제 예정 점포는 서버 시각으로 판정해 뺀다 (ADR-0007). 서버 시각은
  // 삭제 예정 점포가 있을 때만 구해 평소의 사용자 정보 로딩에 Functions 호출을 더하지 않는다.
  // 받지 못하거나 늦으면 기기 시계로 판정한다 — Functions cold start가 앱 시작을 붙잡지 않게 한다
  if (!user.storeInfos.any((info) => info.isScheduledForDeletion)) return user;
  final offset = await ref
      .watch(serverClockOffsetProvider.future)
      .timeout(
        _serverClockTimeout,
        onTimeout: () {
          Logger().w('서버 시각이 늦어 삭제 예정 점포의 기한을 기기 시계로 판정한다');
          return Duration.zero;
        },
      );
  return user.withoutExpiredStores(DateTime.now().add(offset));
}

/// 사용자 정보를 읽은 적이 있으면 마지막으로 읽은 것을, 없으면 처음 읽을 때까지 기다려 돌려준다.
/// 사용자 정보가 바뀌면 [ref]의 Provider를 다시 실행한다
///
/// `currentUserProvider.future`는 다시 읽다 실패하면 자동 재시도가 끝날 때까지 수십 초 동안
/// 완료되지 않아, 그것을 기다리는 화면도 함께 멈춘다
Future<User?> watchLatestUser(Ref ref) {
  // 읽은 적이 있는지는 watch하지 않는다. 처음 읽었을 때 Provider가 두 번 실행된다
  if (!ref.read(currentUserProvider).hasValue) {
    return ref.watch(currentUserProvider.future);
  }
  return Future.value(
    ref.watch(currentUserProvider.select((user) => user.value)),
  );
}

@Riverpod(keepAlive: true)
class AppAuthController extends _$AppAuthController {
  final _logger = Logger();

  @override
  Future<AppStatus> build() async {
    final crashContext = ref.watch(crashContextProvider);
    final status = await _loadStatus();
    crashContext.setKey('app_status', status.name);
    return status;
  }

  Future<AppStatus> _loadStatus() async {
    try {
      final userState = await ref.watch(currentUserProvider.future);

      if (userState == null) {
        return AppStatus.unauthenticated;
      }

      if (userState.isNewUser) {
        return AppStatus.onboarding;
      }

      if (userState.consentsToRenew.isNotEmpty) {
        return AppStatus.consentRequired;
      }

      return AppStatus.authenticated;
    } catch (e) {
      _logger.e('앱 인증 상태 확인 실패', error: e);
      // 다시 읽지 못했다고 동의한 것이 되지는 않는다. error로 바꾸면 막아 둔 홈이 열린다
      if (ref.mounted && state.value == AppStatus.consentRequired) {
        return AppStatus.consentRequired;
      }
      return AppStatus.error;
    }
  }
}
