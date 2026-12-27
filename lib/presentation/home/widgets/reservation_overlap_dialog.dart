import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/exceptions/reservation_exceptions.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/providers/home_reservation_actions_controller.dart';

/// [save]로 예약을 저장한다. 시간이 겹치는 예약이 있어 저장하지 않았으면 그래도 저장할지 묻고,
/// 저장하겠다고 하면 겹쳐도 저장하도록 다시 부른다. 저장했으면 true
///
/// [save]는 [HomeReservationActionsController]로 저장해야 한다. 저장하지 않은 이유를 그 상태에서
/// 읽는다. 다른 이유로 실패한 것은 [save]를 넘긴 쪽이 알린다
Future<bool> saveConfirmingOverlap(
  BuildContext context,
  WidgetRef ref,
  Future<bool> Function({required bool allowOverlap}) save,
) async {
  if (await save(allowOverlap: false)) return true;
  if (!context.mounted) return false;

  final state = ref.read(homeReservationActionsControllerProvider);
  final error = state.error;
  // 앞선 저장을 처리하는 중이라 무시된 호출이면 그 전에 물었던 오류가 상태에 남아 있을 수 있다
  if (state.isLoading || error is! ReservationOverlapException) return false;

  var isConfirmed = false;
  await showCustomAlertDialog(
    context: context,
    title: error.title,
    content: error.content,
    confirmText: '저장',
    waitsForTab: true,
    onConfirmBeforePop: () => isConfirmed = true,
  );
  if (!isConfirmed || !context.mounted) return false;
  return save(allowOverlap: true);
}
