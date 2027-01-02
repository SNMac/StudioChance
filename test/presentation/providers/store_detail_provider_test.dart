import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';

import '../../helpers/fake_entities.dart';
import '../../helpers/mocks.dart';

void main() {
  final provider = storeDetailProvider(fakeStore.id);

  late MockStoreUseCase storeUseCase;
  late Either<Exception, Store?> Function() read;
  late ProviderContainer container;
  late ProviderSubscription<AsyncValue<Store?>> store;

  // 자동 재시도의 시간을 tester.pump로 보낸다
  Future<void> listen(WidgetTester tester) async {
    storeUseCase = MockStoreUseCase();
    when(() => storeUseCase.getStore(any())).thenAnswer((_) async => read());
    container = ProviderContainer(
      overrides: [storeUseCaseProvider.overrideWith((ref) => storeUseCase)],
    );
    addTearDown(container.dispose);
    store = container.listen(provider, (_, _) {});
    await tester.pump();
  }

  for (final (name, error) in [
    ('읽을 권한이 없으면', StorePermissionDeniedException(message: '거부')),
    ('점포가 없으면', StoreNotFoundException(message: '없음')),
  ]) {
    testWidgets('$name null이고 다시 시도하지 않는다', (tester) async {
      read = () => left(error);
      await listen(tester);
      await tester.pump(const Duration(minutes: 1));

      expect(store.read(), const AsyncData<Store?>(null));
      verify(() => storeUseCase.getStore(fakeStore.id)).called(1);
    });
  }

  for (final (name, error) in [
    ('점포를', StoreNetworkException(message: '오프라인')),
    ('멤버의 사용자 문서를', UserNetworkException(message: '오프라인')),
  ]) {
    testWidgets('$name 읽다 난 네트워크 오류는 바로 알리고, 자동으로 다시 읽는다', (tester) async {
      read = () => left(error);
      await listen(tester);
      expect(store.read().error, error);

      read = () => right(fakeStore);
      await tester.pump(const Duration(seconds: 1));

      expect(store.read(), AsyncData<Store?>(fakeStore));
    });
  }

  // 시도할 때마다 Crashlytics에 남는다
  for (final error in [
    StoreDataParsingException(message: '파싱 오류'),
    StoreUnknownException(message: '알 수 없는 오류'),
    Exception('예상하지 못한 오류'),
  ]) {
    testWidgets('${error.runtimeType}은 자동으로 다시 읽지 않는다', (tester) async {
      read = () => left(error);
      await listen(tester);
      expect(store.read(), isA<AsyncError<Store?>>());
      expect(store.read().isLoading, isFalse);

      await tester.pump(const Duration(minutes: 1));
      verify(() => storeUseCase.getStore(fakeStore.id)).called(1);
    });
  }

  testWidgets('다시 읽지 못해도 마지막으로 읽은 점포가 남는다', (tester) async {
    read = () => right(fakeStore);
    await listen(tester);

    read = () => left(StoreNetworkException(message: '오프라인'));
    container.invalidate(provider);
    // 자동 재시도를 기다리는 동안과 모두 끝난 뒤
    for (final wait in const [
      Duration(milliseconds: 10),
      Duration(minutes: 1),
    ]) {
      await tester.pump(wait);
      expect(store.read().hasError, isTrue);
      expect(store.read().value, fakeStore);
    }
  });
}
