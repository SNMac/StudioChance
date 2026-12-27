import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/data/repositories/analytics_repository_impl.dart';
import 'package:studio_chance/data/repositories/user_repository_impl.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case.dart';

part 'consent_use_case_provider.g.dart';

/// 수집을 켜고 끈 순서를 기억하므로 앱에서 하나만 쓴다
@Riverpod(keepAlive: true)
ConsentUseCase consentUseCase(Ref ref) {
  return ConsentUseCaseImpl(
    userRepository: ref.watch(userRepositoryProvider),
    analyticsRepository: ref.watch(analyticsRepositoryProvider),
  );
}
