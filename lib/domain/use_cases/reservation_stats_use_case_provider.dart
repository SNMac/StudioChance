import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:studio_chance/data/repositories/reservation_stats_repository_impl.dart';
import 'package:studio_chance/domain/use_cases/reservation_stats_use_case.dart';

part 'reservation_stats_use_case_provider.g.dart';

@riverpod
ReservationStatsUseCase reservationStatsUseCase(Ref ref) =>
    ReservationStatsUseCaseImpl(ref.watch(reservationStatsRepositoryProvider));
