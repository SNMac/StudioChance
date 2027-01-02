import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:studio_chance/common/exceptions/store_exceptions.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';

part 'store_detail_provider.g.dart';

/// 네트워크 오류만 Riverpod 기본 간격으로 자동으로 다시 시도한다. 그 밖의 실패(파싱 오류 등)는 다시 해도
/// 같고, 시도할 때마다 Crashlytics에 남아 다른 기록을 밀어낸다. 화면의 '다시 시도'로만 다시 부른다
Duration? _retryNetworkError(int retryCount, Object error) => switch (error) {
  // 멤버의 사용자 문서를 읽다 나면 UserNetworkException이다
  StoreNetworkException() ||
  UserNetworkException() => ProviderContainer.defaultRetry(retryCount, error),
  _ => null,
};

/// 점포가 없거나 읽을 권한이 없으면(추방 등) null이다. Rules가 없는 문서도 권한 없음으로 거부해 둘을
/// 구분할 수 없다. 그 밖의 실패는 오류로 던진다
///
/// 화면에서는 `value`와 `hasError`로 읽는다 (docs/ui-patterns.md "불러오지 못했을 때")
@Riverpod(retry: _retryNetworkError)
Future<Store?> storeDetail(Ref ref, String storeId) async {
  final result = await ref.watch(storeUseCaseProvider).getStore(storeId);
  return result.fold(
    (error) => switch (error) {
      StorePermissionDeniedException() || StoreNotFoundException() => null,
      _ => throw error,
    },
    (store) => store,
  );
}
