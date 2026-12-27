import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/exceptions/ocr_exceptions.dart';
import 'package:studio_chance/domain/use_cases/reservation_ocr_use_case.dart';
import 'package:studio_chance/domain/use_cases/reservation_ocr_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/reservation_ocr_controller.dart';

class _MockReservationOcrUseCase extends Mock
    implements ReservationOcrUseCase {}

void main() {
  setUpAll(() => registerFallbackValue(Uint8List(0)));

  // 처리되지 않은 오류로 넘겨야 bootstrap.dart가 Crashlytics에 보낸다
  test('Either에 담기지 않은 예외는 처리되지 않은 오류로도 넘긴다', () async {
    final useCase = _MockReservationOcrUseCase();
    final error = StateError('예상하지 못한 오류');
    when(
      () => useCase.execute(any(), storeSpaceMap: any(named: 'storeSpaceMap')),
    ).thenThrow(error);
    final container = ProviderContainer(
      overrides: [reservationOcrUseCaseProvider.overrideWithValue(useCase)],
    );
    addTearDown(container.dispose);
    container.listen(reservationOcrControllerProvider, (_, _) {});
    final uncaught = <Object>[];

    await runZonedGuarded(
      () => container
          .read(reservationOcrControllerProvider.notifier)
          .analyzeImage(Uint8List(0)),
      (e, _) => uncaught.add(e),
    );

    expect(uncaught, [error]);
    expect(
      container.read(reservationOcrControllerProvider).error,
      isA<OcrUnknownException>(),
    );
  });
}
