import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/widgets/load_failure.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';

/// [storeDetailProvider]가 점포를 불러오지 못했을 때의 안내. '다시 시도'를 누르면 결과가 나올
/// 때까지 로딩 인디케이터를 보여준다
class StoreLoadFailure extends ConsumerStatefulWidget {
  const StoreLoadFailure({
    super.key,
    required this.storeId,
    required this.title,
  });

  final String storeId;
  final String title;

  @override
  ConsumerState<StoreLoadFailure> createState() => _StoreLoadFailureState();
}

class _StoreLoadFailureState extends ConsumerState<StoreLoadFailure> {
  /// 사용자가 누른 재시도만 표시한다. 자동 재시도 중에도 상태는 `isLoading`이라 그것으로는
  /// 구분할 수 없다
  bool _isRetrying = false;

  void _retry() {
    setState(() => _isRetrying = true);
    ref.invalidate(storeDetailProvider(widget.storeId));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(storeDetailProvider(widget.storeId), (previous, next) {
      // 다시 읽는 동안에는 이전 오류가 그대로 남아 있다
      if (!_isRetrying || identical(next.error, previous?.error)) return;
      setState(() => _isRetrying = false);
    });

    return Stack(
      alignment: Alignment.center,
      children: [
        // 안내를 숨겨도 자리는 남겨 아래 내용이 움직이지 않게 한다
        Visibility(
          visible: !_isRetrying,
          maintainState: true,
          maintainAnimation: true,
          maintainSize: true,
          child: LoadFailure(title: widget.title, onRetry: _retry),
        ),
        if (_isRetrying) const CircularProgressIndicator.adaptive(),
      ],
    );
  }
}
