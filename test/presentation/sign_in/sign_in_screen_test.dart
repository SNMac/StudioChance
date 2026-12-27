import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:studio_chance/common/exceptions/app_exception.dart';
import 'package:studio_chance/common/exceptions/auth_exceptions.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/constants/app_constants.dart';
import 'package:studio_chance/domain/use_cases/auth_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_info_provider.dart';
import 'package:studio_chance/presentation/sign_in/screens/sign_in_screen.dart';

import '../../helpers/mocks.dart';

/// 로그인하지 못한 사용자는 마이페이지의 '문의하기'를 쓸 수 없고, 로그인 실패는
/// Crashlytics에도 남지 않는다. 안내 창에서 바로 문의할 수 있어야 한다.
void main() {
  /// Google 로그인이 [error]로 실패한 화면을 만들고, 열려고 한 메일 주소를 돌려준다
  Future<List<String>> failSignIn(WidgetTester tester, Exception error) async {
    final launched = <String>[];
    const urlLauncher = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(urlLauncher, (call) async {
      if (call.method != 'launch') return null;
      launched.add((call.arguments as Map)['url'] as String);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(urlLauncher, null));

    final authUseCase = MockAuthUseCase();
    when(() => authUseCase.signInWithGoogle())
        .thenAnswer((_) async => left(error));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authUseCaseProvider.overrideWithValue(authUseCase),
          packageInfoProvider.overrideWith(
            (ref) async => PackageInfo(
              appName: 'Studio Chance',
              packageName: 'com.example',
              version: '1.2.3',
              buildNumber: '45',
            ),
          ),
          deviceSummaryProvider.overrideWith(
            (ref) async => (os: 'Android 12', model: 'samsung SM-G977N'),
          ),
          installationIdProvider.overrideWith((ref) async => null),
        ],
        child: MaterialApp.router(
          routerConfig: GoRouter(
            routes: [
              GoRoute(path: '/', builder: (_, _) => const SignInScreen()),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Google로 로그인'));
    await tester.pumpAndSettle();
    return launched;
  }

  for (final (description, error, errorCode)
      in <(String, AppException, String)>[
        (
          '원본 코드가 있으면 함께',
          AuthOperationNotAllowedException(
            message: '',
            code: 'operation-not-allowed',
          ),
          'AuthOperationNotAllowedException (operation-not-allowed)',
        ),
        (
          '원본 코드가 없으면 예외 이름만',
          AuthUnknownException(message: 'Google idToken이 null입니다.'),
          'AuthUnknownException\n',
        ),
      ]) {
    testWidgets('실패를 알리고, 문의하기는 오류 코드가 담긴 메일을 연다: $description', (
      tester,
    ) async {
      final launched = await failSignIn(tester, error);
      expect(find.text(error.title), findsOneWidget);

      await tester.tap(find.text('문의하기'));
      await tester.pumpAndSettle();

      expect(launched.single, startsWith('mailto:$supportEmail?'));
      expect(
        Uri.decodeComponent(launched.single),
        contains('오류 코드: $errorCode'),
      );
    });
  }

  testWidgets('닫기를 누르면 메일을 열지 않고 로그인 화면으로 돌아간다', (tester) async {
    final error = AuthUnknownException(message: '');
    final launched = await failSignIn(tester, error);

    await tester.tap(find.text('닫기'));
    await tester.pumpAndSettle();

    expect(find.text(error.title), findsNothing);
    expect(find.text('Google로 로그인'), findsOneWidget);
    expect(launched, isEmpty);
  });

  for (final error in <AppException>[
    AuthNetworkException(message: ''),
    UserNetworkException(message: ''),
  ]) {
    testWidgets('네트워크 오류는 확인만 보여준다: ${error.runtimeType}', (tester) async {
      await failSignIn(tester, error);

      expect(find.text(error.title), findsOneWidget);
      expect(find.text('확인'), findsOneWidget);
      expect(find.text('문의하기'), findsNothing);
    });
  }

  testWidgets('사용자가 취소하면 알리지 않는다', (tester) async {
    final error = AuthCancelledException(message: '');
    await failSignIn(tester, error);

    expect(find.text(error.title), findsNothing);
    expect(find.text('문의하기'), findsNothing);
  });
}
