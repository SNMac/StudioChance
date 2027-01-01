import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/exceptions/app_exception.dart';
import 'package:studio_chance/domain/entities/reservation_ocr_result.dart';
import 'package:studio_chance/domain/entities/store_summary.dart';
import 'package:studio_chance/presentation/commons/extensions/context_route.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/image_preview_page.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/text_action_button.dart';
import 'package:studio_chance/presentation/home/widgets/screenshot_consent.dart';
import 'package:studio_chance/presentation/providers/home_reservation_actions_controller.dart';
import 'package:studio_chance/presentation/providers/reservation_ocr_controller.dart';

/// 스크린샷 자동 입력 — 예약 등록 창과 예약 수정 창이 공유한다.
///
/// 읽은 값을 넣는 규칙은 두 창이 달라 각자 [applyOcrResult]에 둔다. 호스트는 build에서
/// [listenOcrResult]를 부른다.
mixin ReservationScreenshotInput<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {
  /// 이미지를 확정한 뒤 분석을 시작하기 전까지 공간 옵션을 조회하는 중인지.
  /// 분석 상태는 아직 로딩이 아니라서 따로 기억해 자동 입력 버튼을 끈다
  bool _isPreparingOcr = false;

  /// 예약할 수 있는 점포. 스크린샷에서 읽을 점포와 공간의 후보다
  List<StoreSummary> get availableStores;

  /// 지금 자동 입력 결과를 넣을 수 있는지
  bool get canApplyOcrResult => true;

  void applyOcrResult(ReservationOcrResult result);

  /// 스크린샷 자동 입력을 준비하거나 분석하는 중인지. 저장·삭제하는 도중에 동의 창이나 결과 알림이
  /// 예약 창 위에 뜨면 예약 창 대신 그 창이 닫히므로, 그동안 저장·삭제를 막는다
  bool watchIsReadingScreenshot() =>
      ref.watch(reservationOcrControllerProvider.select((s) => s.isLoading)) ||
      _isPreparingOcr;

  void listenOcrResult() {
    ref.listen(reservationOcrControllerProvider, (_, next) {
      if (!mounted || !canApplyOcrResult) return;
      next.whenOrNull(
        data: (result) {
          if (result != null) applyOcrResult(result);
        },
        error: (e, _) {
          if (e is AppException && !e.isSilentable) {
            showCustomAlertDialog(
              context: context,
              title: e.title,
              content: e.content,
              showCancel: false,
              waitsForTab: true,
            );
          } else {
            showCustomAlertDialog(
              context: context,
              title: 'OCR 오류',
              content: '스크린샷 분석에 실패했습니다.\n잠시 후 다시 시도해 주세요.',
              showCancel: false,
              waitsForTab: true,
            );
          }
        },
      );
    });
  }

  void showOcrUnmatchedAlert(List<String> unmatched) {
    if (unmatched.isEmpty || !mounted) return;
    showCustomAlertDialog(
      context: context,
      title: '자동 입력 확인 필요',
      content: '다음 항목을 직접 확인해 주세요:\n${unmatched.join(', ')}',
      showCancel: false,
      waitsForTab: true,
    );
  }

  Widget buildOcrButton() {
    final isLoading = ref.watch(
      reservationOcrControllerProvider.select((s) => s.isLoading),
    );
    return TextActionButton(
      title: isLoading ? '분석 중...' : '스크린샷으로 자동 입력',
      fontWeight: FontWeight.normal,
      onPressed: isLoading
          ? () => showCustomAlertDialog(
              context: context,
              title: '자동 입력 취소',
              content: '스크린샷 분석을 중단할까요?',
              confirmText: '중단',
              cancelText: '계속',
              onConfirmAfterPop: () =>
                  ref.read(reservationOcrControllerProvider.notifier).cancel(),
            )
          : _isPreparingOcr
          ? null
          : _handleOcrButtonTap,
    );
  }

  Future<void> _handleOcrButtonTap() async {
    setState(() => _isPreparingOcr = true);
    try {
      await _startOcr();
    } finally {
      if (mounted) setState(() => _isPreparingOcr = false);
    }
  }

  Future<void> _startOcr() async {
    if (!await ensureScreenshotConsent(context, ref)) return;
    if (!mounted || !context.isInVisibleTab) return;

    final bytes = await ref
        .read(reservationOcrControllerProvider.notifier)
        .pickForPreview();
    if (bytes == null || !mounted) return;
    final confirmed = await showImagePreviewPage(context, bytes);
    if (!confirmed || !mounted) return;

    // 이미지 확정 후 모든 점포의 공간 옵션 병렬 조회
    final notifier = ref.read(
      homeReservationActionsControllerProvider.notifier,
    );
    final allSpaceOptions = await Future.wait(
      availableStores.map((s) => notifier.getStoreSpaceOptions(s.id)),
    );
    // 조회하는 사이 편집을 취소했으면 스크린샷을 보내지 않는다
    if (!mounted || !canApplyOcrResult) return;

    // 점포명이 프롬프트의 매칭 키이므로, 이름이 중복되면 목록 전달 자체를 생략
    final storeNames = availableStores.map((s) => s.name).toList();
    final hasDuplicateStoreNames =
        storeNames.toSet().length != storeNames.length;

    final storeSpaceMap = <String, List<String>>{};
    if (!hasDuplicateStoreNames) {
      for (var i = 0; i < availableStores.length; i++) {
        final spaces = allSpaceOptions[i];
        if (spaces != null && spaces.isNotEmpty) {
          storeSpaceMap[availableStores[i].name] = spaces
              .map((s) => s.name)
              .toList();
        }
      }
    }

    ref
        .read(reservationOcrControllerProvider.notifier)
        .analyzeImage(
          bytes,
          storeSpaceMap: storeSpaceMap.isNotEmpty ? storeSpaceMap : null,
        );
  }
}
