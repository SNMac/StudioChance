import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/data/repositories/analytics_repository_impl.dart';
import 'package:studio_chance/data/repositories/user_repository_impl.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case.dart';

part 'consent_use_case_provider.g.dart';

@riverpod
ConsentUseCase consentUseCase(Ref ref) {
  return ConsentUseCaseImpl(
    userRepository: ref.watch(userRepositoryProvider),
    analyticsRepository: ref.watch(analyticsRepositoryProvider),
  );
}
