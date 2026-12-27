import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_chance/common/utils/crash_context.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

import '../../helpers/fake_crash_context.dart';
import '../../helpers/fake_entities.dart';

void main() {
  Future<FakeCrashContext> crashContextAfterLoading(
    Future<User?> Function() loadUser,
  ) async {
    final crashContext = FakeCrashContext();
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        crashContextProvider.overrideWithValue(crashContext),
        currentUserProvider.overrideWith((ref) => loadUser()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(appAuthControllerProvider.future);
    return crashContext;
  }

  test('로그인 상태를 Crashlytics 기록에 싣는다', () async {
    final signedOut = await crashContextAfterLoading(() async => null);
    final signedIn = await crashContextAfterLoading(() async => fakeUser);
    final failed = await crashContextAfterLoading(
      () async => throw Exception('사용자 정보 로딩 실패'),
    );

    expect(signedOut.keys['app_status'], 'unauthenticated');
    expect(signedIn.keys['app_status'], 'authenticated');
    expect(failed.keys['app_status'], 'error');
  });
}
