import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/domain/entities/price_setting.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/entities/store_summary.dart';
import 'package:studio_chance/common/enums/payment_method.dart';
import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/utils/date_time_calendar_days.dart';
import 'package:studio_chance/presentation/colors.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/context_route.dart';
import 'package:studio_chance/presentation/commons/extensions/phone_formatter.dart';
import 'package:studio_chance/presentation/commons/extensions/price_formatter.dart';
import 'package:studio_chance/presentation/commons/store_input/store_edit_launcher.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/app_bar_action_button.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/modal_app_bar.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_navigation_button.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_popup_button.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_text_label.dart';
import 'package:studio_chance/presentation/commons/widgets/loading_overlay.dart';
import 'package:studio_chance/presentation/commons/widgets/modal_grabber.dart';
import 'package:studio_chance/presentation/commons/widgets/safe_area_with_padding.dart';
import 'package:studio_chance/presentation/home/widgets/reservation_overlap_dialog.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/holiday_price_note.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/price_breakdown_sheet.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_form_sections.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_screenshot_input.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_status_icon.dart';
import 'package:studio_chance/presentation/providers/consent_controller.dart';
import 'package:studio_chance/presentation/providers/holiday_calendar_controller.dart';
import 'package:studio_chance/presentation/providers/home_reservation_actions_controller.dart';
import 'package:studio_chance/domain/entities/reservation_ocr_result.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/store_color_dot.dart';

/// 예약 생성 완료 콜백. 저장에 성공했는지를 돌려준다.
///
/// [allowOverlap]이 true면 사용자가 시간이 겹치는 예약이 있어도 저장하기로 했다는 뜻이다.
/// 실패를 사용자에게 알리는 것은 호출한 쪽이 한다. 겹치는 예약이 있다는 것만 모달이 직접 묻는다.
typedef ReservationCreatedCallback = Future<bool> Function(
  Reservation reservation, {
  required bool allowOverlap,
});

/// 예약 생성 모달 (편집 모드 전용, [onSaved]가 성공하면 닫힘).
class ReservationCreateModal extends ConsumerStatefulWidget {
  const ReservationCreateModal({
    super.key,
    required this.initialReservation,
    required this.onSaved,
    required this.maxAvailableHeight,
    this.availableStores,
    this.initialSpaceOptions,
  });

  final Reservation initialReservation;

  /// 저장 탭 시 생성할 Reservation을 전달하는 콜백.
  final ReservationCreatedCallback onSaved;

  final double maxAvailableHeight;

  /// 예약 점포 선택 팝업에 표시할 점포 목록.
  /// null이면 [initialReservation.storeSummary] 단일 항목으로 fallback.
  final List<StoreSummary>? availableStores;

  /// 모달 오픈 전 선 조회된 공간 옵션. 제공되면 내부 async 로드를 스킵한다.
  final List<SpaceOption>? initialSpaceOptions;

  @override
  ConsumerState<ReservationCreateModal> createState() =>
      _ReservationCreateModalState();
}

class _ReservationCreateModalState extends ConsumerState<ReservationCreateModal>
    with StoreEditLauncher, ReservationScreenshotInput {
  // ── 편집 상태 ─────────────────────────────────────────────────────────────
  late StoreSummary _storeSummary;
  late ReservationStatus _status;
  late bool _isAllDay;
  late DateTime _startTime;
  late DateTime _endTime;
  late ReservationPlatform _platform;
  late PaymentMethod _paymentMethod;

  bool _isStartPickerOpen = false;
  bool _isEndPickerOpen = false;

  // ── 텍스트 컨트롤러 ──────────────────────────────────────────────────────
  late final TextEditingController _nameController;
  late final TextEditingController _headCountController;
  late final TextEditingController _phoneController;
  late final TextEditingController _memoController;
  late final TextEditingController _adjustmentController;

  // ── 스크롤 컨트롤러 ──────────────────────────────────────────────────────
  late final ScrollController _scrollController;

  // ── 공간 옵션 / 가격 설정 ──────────────────────────────────────────────────
  List<SpaceOption> _spaceOptions = const [];
  bool _isLoadingSpaceOptions = true;

  /// 공간 목록 조회가 실패했는지 — 실패와 '공간 없음'이 둘 다 빈 목록이 되므로 따로 기억한다
  bool _spaceOptionsLoadFailed = false;
  String? _spaceOptionId;
  int _calculatedPrice = 0;
  String? _pendingSpaceNameFromOcr;

  /// 자동 입력이 읽지 못해 사용자가 직접 확인해야 하는 항목. 공간 목록을 받으면 알린다
  List<String> _pendingOcrUnmatched = const [];

  // ── 입력한 숫자 ───────────────────────────────────────────────────────────
  int get _headCount => int.tryParse(_headCountController.text) ?? 0;

  int get _adjustment =>
      ReservationAdjustmentField.amountOf(_adjustmentController);

  // ── 유효성 ───────────────────────────────────────────────────────────────
  bool get _isValid {
    return _nameController.text.trim().isNotEmpty &&
        _headCount > 0 &&
        _phoneController.text.trim().isNotEmpty &&
        (_isAllDay || _startTime.isBefore(_endTime)) &&
        // 공간 목록을 받기 전에 저장하면 고르지 않은 공간의 예약이 된다
        !_isLoadingSpaceOptions &&
        _spaceOptions.isNotEmpty;
  }

  @override
  List<StoreSummary> get availableStores =>
      widget.availableStores ?? [widget.initialReservation.storeSummary];

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _initFields(widget.initialReservation);
    _spaceOptionId = widget.initialReservation.spaceOptionId;
    // 앱을 켜둔 사이 공휴일 달력이 바뀌었을 수 있으므로 모달을 열 때 다시 조회한다
    ref
        .read(holidayCalendarControllerProvider.notifier)
        .refreshYears(widget.initialReservation.pricedYears);

    final initial = widget.initialSpaceOptions;
    if (initial != null) {
      _isLoadingSpaceOptions = false;
      _spaceOptions = initial;
      _spaceOptionId ??= initial.isNotEmpty ? initial.first.id : null;
      // 공간 옵션을 미리 받았으면 로드 완료 콜백이 없으므로 첫 프레임 뒤 직접 계산한다
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _recalculatePrice();
      });
    } else {
      _loadSpaceOptions(widget.initialReservation.storeSummary.id);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nameController.dispose();
    _headCountController.dispose();
    _phoneController.dispose();
    _memoController.dispose();
    _adjustmentController.dispose();
    super.dispose();
  }

  void _initFields(Reservation r) {
    _storeSummary = r.storeSummary;
    _status = r.status;
    _isAllDay = r.isAllDay;
    _startTime = r.startTime;
    _endTime = r.endTime;
    _platform = r.platform;
    _paymentMethod = r.paymentMethod;

    _nameController = TextEditingController(text: r.customerName);
    _headCountController = TextEditingController(
      text: r.headCount > 0 ? r.headCount.toString() : '',
    );
    _phoneController = TextEditingController(
      text: r.customerPhone.formattedPhone,
    );
    _memoController = TextEditingController(text: r.memo);
    _adjustmentController = TextEditingController(
      text: ReservationAdjustmentField.textOf(r.priceAdjustment),
    );
  }

  // ── 가격 계산 ─────────────────────────────────────────────────────────────

  void _loadSpaceOptions(String storeId) {
    ref
        .read(homeReservationActionsControllerProvider.notifier)
        .getStoreSpaceOptions(storeId)
        .then((spaces) {
          if (!mounted) return;
          final animation = ModalRoute.of(context)?.animation;
          // 모달 오픈 애니메이션이 진행 중이면 완료 후 setState 실행
          if (animation != null &&
              animation.status != AnimationStatus.completed) {
            late final void Function(AnimationStatus) listener;
            listener = (status) {
              if (status == AnimationStatus.completed) {
                animation.removeStatusListener(listener);
                _applySpaceOptions(storeId, spaces);
              }
            };
            animation.addStatusListener(listener);
          } else {
            _applySpaceOptions(storeId, spaces);
          }
        });
  }

  /// 점포를 바꾸고 이전 점포의 공간과 요금을 지운다. 새 점포의 공간 목록은 부른 쪽이 받는다
  void _switchStore(StoreSummary store) {
    setState(() {
      _storeSummary = store;
      _spaceOptions = const [];
      _isLoadingSpaceOptions = true;
      _spaceOptionId = null;
      _calculatedPrice = 0;
    });
  }

  /// 공간 목록을 받지 못하면 저장할 수 없다. 창을 닫으면 입력한 내용이 사라지므로 여기서 다시 받는다
  void _reloadSpaceOptions() {
    setState(() => _isLoadingSpaceOptions = true);
    _loadSpaceOptions(_storeSummary.id);
  }

  void _applySpaceOptions(String storeId, List<SpaceOption>? spaces) {
    // 받는 사이 점포를 바꿨으면 버린다 — 새 점포의 예약에 이전 점포의 공간이 들어간다
    if (!mounted || _storeSummary.id != storeId) return;
    final loaded = spaces ?? const [];
    if (loaded.isEmpty) {
      setState(() {
        _isLoadingSpaceOptions = false;
        _spaceOptionsLoadFailed = spaces == null;
      });
      showCustomAlertDialog(
        context: context,
        title: '공간 정보 오류',
        content: '예약 공간 정보를 불러오지 못했습니다.\n잠시 후 다시 시도해 주세요.',
        showCancel: false,
        waitsForTab: true,
      );
      // 앞서 받은 목록이 남아 있으면 저장할 수 있으므로 그 목록으로 마친다
      if (_spaceOptions.isNotEmpty) _finishOcr(_spaceOptions);
      return;
    }
    setState(() {
      _isLoadingSpaceOptions = false;
      _spaceOptions = loaded;
      if (!loaded.any((s) => s.id == _spaceOptionId)) {
        // 처음 불러왔거나, 요금 설정에서 선택했던 공간을 지우고 돌아온 경우
        _spaceOptionId = loaded.first.id;
      }
    });
    _finishOcr(loaded);
  }

  /// 자동 입력이 읽은 공간을 고르고, 직접 확인할 항목을 알린다.
  ///
  /// 공간 목록을 받은 뒤에만 부른다. 목록을 받지 못하면 저장할 수 없으므로, 받을 때까지 남겨 두어도
  /// 알리지 않은 채 저장되지 않는다.
  void _finishOcr(List<SpaceOption> spaces) {
    final spaceName = _pendingSpaceNameFromOcr;
    final unmatched = [..._pendingOcrUnmatched];
    _pendingSpaceNameFromOcr = null;
    _pendingOcrUnmatched = const [];
    if (spaceName != null) {
      final matched = spaces.where((s) => s.name == spaceName).firstOrNull;
      if (matched != null) {
        setState(() => _spaceOptionId = matched.id);
      } else {
        unmatched.add('공간');
      }
    }
    _recalculatePrice();
    showOcrUnmatchedAlert(unmatched);
  }

  /// 선택된 공간의 요금표. 공간 목록이 비어 있으면 null.
  PriceSetting? get _priceSetting =>
      _spaceOptions.spaceFor(_spaceOptionId)?.priceSetting;

  /// 새 예약에는 공휴일 스냅샷이 없으므로 현재 공휴일 달력으로 판정한다.
  /// 모르는 연도는 공휴일이 아닌 것으로 본다 (UseCase와 같은 규칙).
  bool _isHoliday(DateTime date) => ref
      .read(holidayCalendarControllerProvider)
      .calendar
      .isHolidayForPricing(date);

  void _recalculatePrice() {
    final priceSetting = _priceSetting;
    if (priceSetting == null) return;
    // 날짜가 바뀌어 다른 연도가 필요하면 불러온다 — 도착하면 build의 listen이 다시 계산한다
    ref
        .read(holidayCalendarControllerProvider.notifier)
        .ensureYears(
          pricedYearsOf(start: _startTime, end: _endTime, isAllDay: _isAllDay),
        );
    final price = priceSetting.calculatePrice(
      start: _startTime,
      end: _endTime,
      headCount: _headCount,
      isAllDay: _isAllDay,
      isHoliday: _isHoliday,
    );
    setState(() => _calculatedPrice = price);
  }

  /// 요금 계산 내역 시트 — 새 예약은 항상 점포의 현재 요금표와 현재 공휴일 달력으로 계산한다
  void _onPricePressed() {
    final hasNoSpaces =
        !_isLoadingSpaceOptions &&
        !_spaceOptionsLoadFailed &&
        _spaceOptions.isEmpty;
    showPriceBreakdownSheet(
      context,
      breakdown: _priceSetting?.breakdownPrice(
        start: _startTime,
        end: _endTime,
        headCount: _headCount,
        isAllDay: _isAllDay,
        isHoliday: _isHoliday,
      ),
      unavailableReason: hasNoSpaces
          ? PriceBreakdownUnavailableReason.noSpacePrice
          : PriceBreakdownUnavailableReason.notLoaded,
      calculatedPrice: _calculatedPrice,
      adjustment: _adjustment,
      holidayNamesOf: ref
          .read(holidayCalendarControllerProvider)
          .calendar
          .namesOn,
      onOpenPriceSetting: canEditStore(_storeSummary.id)
          ? _openPriceSetting
          : null,
    );
  }

  /// 모달을 연 채 그 위에 점포 요금 설정을 연다. 저장하고 돌아오면 공간 목록을 다시 불러와
  /// 요금을 다시 계산한다 — 입력 중인 예약은 그대로 남는다
  Future<void> _openPriceSetting() async {
    final storeId = _storeSummary.id;
    final saved = await openStoreEdit(storeId, spaceOptionId: _spaceOptionId);
    if (!saved || !mounted || _storeSummary.id != storeId) return;
    _reloadSpaceOptions();
  }

  @override
  void applyOcrResult(ReservationOcrResult result) {
    final unmatched = <String>[];
    final startTime = result.bookableStartTime;
    final isAllDay = result.isAllDay ?? false;
    final readEndTime = result.bookableEndTime;
    // 자정을 넘긴 퇴실을 입실과 같은 날짜로 읽으면(예: 22:00~02:00) 저장할 수 없는 시각이 된다.
    // 입실보다 늦지 않은 퇴실은 읽지 못한 것으로 본다
    final endTime =
        !isAllDay &&
            startTime != null &&
            readEndTime != null &&
            !readEndTime.isAfter(startTime)
        ? null
        : readEndTime;

    setState(() {
      if (result.customerName != null) {
        _nameController.text = result.customerName!;
      } else {
        _nameController.text = '';
        unmatched.add('예약자명');
      }
      // 0명으로는 저장할 수 없으므로 읽지 못한 것으로 본다
      if (result.headCount case final headCount? when headCount > 0) {
        _headCountController.text = headCount.toString();
      } else {
        _headCountController.text = '';
        unmatched.add('인원');
      }
      if (result.customerPhone != null) {
        _phoneController.text = result.customerPhone!.formattedPhone;
      } else {
        _phoneController.text = '';
        unmatched.add('연락처');
      }
      if (startTime != null) {
        _startTime = startTime;
      } else {
        unmatched.add('시작 시간');
      }
      if (endTime != null) {
        _endTime = endTime;
      } else {
        if (result.endTime != null || (startTime != null && !isAllDay)) {
          unmatched.add('종료 시간');
        }
        // 자동 입력하기 전 퇴실을 그대로 두면 읽은 입실과 이어져 며칠짜리 예약이 될 수 있다
        if (startTime != null) {
          _endTime = pushedReservationEnd(startTime, isAllDay: isAllDay);
        }
      }
      _isAllDay = isAllDay;
      if (_isAllDay) {
        // 읽은 시각을 그대로 두면 하루종일인데 그 시간만 쓰는 예약으로 저장된다.
        // 입실만 읽었으면 퇴실은 자동 입력하기 전 값이라 쓰지 않는다
        final range = allDayRangeOf(
          start: _startTime,
          end: startTime == null ? _endTime : endTime,
        );
        _startTime = range.start;
        _endTime = range.end;
      }
      // 열린 휠은 이전 값에 머물러 있어, 돌리면 읽은 값을 이전 값 기준으로 덮어쓴다
      _isStartPickerOpen = false;
      _isEndPickerOpen = false;
      _platform = result.platform ?? ReservationPlatform.other;
      // 직접 입력할 때와 같은 글자 수까지만 넣는다
      _memoController.text = (result.memo ?? '').characters
          .take(maxMemoCharCount)
          .toString();
    });

    final ocrStoreName = result.storeName;
    StoreSummary? changedStore;
    if (ocrStoreName != null && availableStores.length > 1) {
      // 동일 이름 점포가 2개 이상이면 어느 쪽인지 특정할 수 없으므로 모호한 매칭으로 처리
      final candidates = availableStores
          .where((s) => s.name == ocrStoreName)
          .toList();
      final matchedStore = candidates.length == 1 ? candidates.first : null;
      if (matchedStore == null) {
        unmatched.add('점포');
      } else if (matchedStore.id != _storeSummary.id) {
        changedStore = matchedStore;
        _switchStore(matchedStore);
      }
    }

    _pendingSpaceNameFromOcr = result.spaceName;
    _pendingOcrUnmatched = unmatched;
    if (changedStore != null) {
      _loadSpaceOptions(changedStore.id);
    } else if (!_isLoadingSpaceOptions) {
      if (_spaceOptions.isNotEmpty) {
        _finishOcr(_spaceOptions);
      } else {
        _reloadSpaceOptions();
      }
    }
    // 이미 받는 중이면 도착할 때 _applySpaceOptions가 마친다
  }

  // ── 액션 ─────────────────────────────────────────────────────────────────

  /// 취소 버튼·뒤로 가기·바깥 탭으로 닫으려 할 때. 입력한 내용이 있으면 버려도 되는지 묻는다
  void _onCloseRequested() {
    final isSaving = ref
        .read(homeReservationActionsControllerProvider)
        .isLoading;
    if (isSaving || !context.isCurrentScreen) return;
    // 확인 창이 닫힐 때 입력칸이 다시 포커스를 받아 키보드가 올라오지 않게 한다
    FocusManager.instance.primaryFocus?.unfocus();
    if (_edited.hasSameInputAs(widget.initialReservation, _spaceOptions)) {
      Navigator.pop(context);
      return;
    }
    showCustomAlertDialog(
      context: context,
      title: '예약 등록을 취소할까요?',
      content: '입력한 내용은 저장되지 않습니다.',
      onConfirmAfterPop: () {
        if (mounted && context.isCurrentScreen) Navigator.pop(context);
      },
    );
  }

  /// 지금 입력한 값으로 만든 예약
  Reservation get _edited {
    final calculatedPrice = _calculatedPrice;
    final priceAdjustment = _adjustment;
    return widget.initialReservation.copyWith(
      storeSummary: _storeSummary,
      status: _status,
      customerName: _nameController.text.trim(),
      headCount: _headCount,
      customerPhone: _phoneController.text.replaceAll('-', '').trim(),
      memo: _memoController.text,
      isAllDay: _isAllDay,
      startTime: _startTime,
      endTime: _endTime,
      platform: _platform,
      paymentMethod: _paymentMethod,
      calculatedPrice: calculatedPrice,
      priceAdjustment: priceAdjustment,
      totalPrice: calculatedPrice + priceAdjustment,
      spaceOptionId: _spaceOptionId,
    );
  }

  Future<void> _onSavePressed() async {
    FocusScope.of(context).unfocus();
    final newReservation = _edited;
    final succeeded = await saveConfirmingOverlap(
      context,
      ref,
      ({required allowOverlap}) =>
          widget.onSaved(newReservation, allowOverlap: allowOverlap),
    );
    // 오프라인 등으로 실패하면 입력한 내용을 잃지 않도록 모달을 열어 둔다
    // 저장하는 동안 알림을 눌러 다른 탭으로 갔어도 닫는다. 그래서 다른 탭까지 보는
    // isCurrentScreen이 아니라 이 탭에서 맨 위인지만 본다
    if (succeeded && mounted && (ModalRoute.isCurrentOf(context) ?? false)) {
      Navigator.pop(context);
    }
  }

  void _onAllDayChanged(bool value) {
    setState(() {
      _isAllDay = value;
      if (value) {
        final range = allDayRangeOf(start: _startTime);
        _startTime = range.start;
        _endTime = range.end;
      }
      _isStartPickerOpen = false;
      _isEndPickerOpen = false;
    });
    _recalculatePrice();
  }

  // ── 빌드 ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // 공휴일 달력이 도착하거나 바뀌면 가격을 다시 계산한다
    ref.listen(
      holidayCalendarControllerProvider.select((s) => s.calendar),
      (_, _) => _recalculatePrice(),
    );
    final isSaving = ref.watch(
      homeReservationActionsControllerProvider.select((s) => s.isLoading),
    );
    final isReadingScreenshot = watchIsReadingScreenshot();
    final isSavingConsent = ref.watch(
      consentControllerProvider.select((s) => s.isLoading),
    );
    listenOcrResult();
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      // 입력한 내용이 있는지는 닫으려 할 때 본다. 메모처럼 화면을 다시 그리지 않는 입력도 있다
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onCloseRequested();
      },
      child: SizedBox(
        height: widget.maxAvailableHeight,
        child: Material(
          color: context.systemGroupedBackground,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(modalTopCornerRadius),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Opacity(opacity: 0.0, child: ModalGrabber()),
                  ModalAppBar(
                    title: '예약 등록',
                    leading: AppBarActionButton(
                      label: '취소',
                      isRegularWeight: true,
                      onPressed: _onCloseRequested,
                    ),
                    actions: [
                      AppBarActionButton(
                        label: '저장',
                        onPressed: _isValid && !isReadingScreenshot
                            ? _onSavePressed
                            : null,
                      ),
                    ],
                  ),
                  Expanded(
                    child: Padding(
                      // 키보드 높이만큼 스크롤 영역을 줄여 포커스한 입력칸이 키보드 위로 스크롤되게 한다
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.viewInsetsOf(context).bottom,
                      ),
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        child: _buildBody(textTheme),
                      ),
                    ),
                  ),
                ],
              ),
              LoadingOverlay(
                isLoading: showStoreEditOverlay || isSaving || isSavingConsent,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(TextTheme textTheme) {
    return SafeAreaWithPadding(
      top: false,
      padding: const EdgeInsetsDirectional.fromSTEB(
        horizontalPadding,
        16,
        horizontalPadding,
        32,
      ),
      child: Column(
        spacing: 20,
        children: [
          buildOcrButton(),
          _buildSection1(),
          _buildSection2(),
          _buildSection3(),
          _buildSection4(textTheme),
        ],
      ),
    );
  }

  // ── 섹션 1: 기본 정보 ────────────────────────────────────────────────────

  Widget _buildSection1() {
    return GroupedFormContainer(
      children: [
        TitlePopupButton<StoreSummary>(
          title: '예약 점포',
          selectedValue: _storeSummary,
          items: availableStores,
          itemLabelBuilder: (s) => s.displayName,
          itemLeadingBuilder: (s) => StoreColorDot(color: s.color),
          onSelected: (s) {
            // 이미 고른 점포를 눌러도 불린다. 고른 공간과 받아 둔 공간 목록을 지우지 않는다
            if (s.id == _storeSummary.id) return;
            _switchStore(s);
            // 이전 점포의 공간 이름이다
            _pendingSpaceNameFromOcr = null;
            _loadSpaceOptions(s.id);
          },
        ),
        // 로딩 중에도 행을 항상 렌더링해 레이아웃을 안정적으로 유지.
        // 애니메이션 완료 후 setState가 실행되므로 애니메이션 끊김 없음.
        // 에러로 빈 배열이 되면 다시 불러오는 행으로 바꾼다.
        if (_isLoadingSpaceOptions)
          const TitleTextLabel(title: '예약 공간', content: '—')
        else if (_spaceOptions.isNotEmpty)
          TitlePopupButton<SpaceOption>(
            title: '예약 공간',
            selectedValue: _spaceOptions.spaceFor(_spaceOptionId)!,
            items: _spaceOptions,
            itemLabelBuilder: (s) => s.name,
            onSelected: (s) {
              setState(() => _spaceOptionId = s.id);
              _recalculatePrice();
            },
          )
        else
          TitleNavigationButton(
            title: '예약 공간',
            content: '다시 불러오기',
            contentColor: Theme.of(context).colorScheme.primary,
            showChevron: false,
            onPressed: _reloadSpaceOptions,
          ),
        TitlePopupButton<ReservationStatus>(
          title: '예약 상태',
          selectedValue: _status,
          items: ReservationStatus.values,
          itemLabelBuilder: (s) => s.displayName,
          itemLeadingBuilder: (s) => ReservationStatusIcon(status: s, size: 16),
          onSelected: (s) => setState(() => _status = s),
        ),
      ],
    );
  }

  // ── 섹션 2: 예약자 정보 ──────────────────────────────────────────────────

  Widget _buildSection2() {
    return ReservationCustomerSection(
      nameController: _nameController,
      headCountController: _headCountController,
      phoneController: _phoneController,
      memoController: _memoController,
      onChanged: () => setState(() {}),
      onHeadCountChanged: () {
        setState(() {});
        _recalculatePrice();
      },
    );
  }

  // ── 섹션 3: 일시 정보 ────────────────────────────────────────────────────

  Widget _buildSection3() {
    return ReservationPeriodSection(
      isAllDay: _isAllDay,
      startTime: _startTime,
      endTime: _endTime,
      isStartPickerOpen: _isStartPickerOpen,
      isEndPickerOpen: _isEndPickerOpen,
      onAllDayChanged: _onAllDayChanged,
      onStartPickerToggled: () => setState(() {
        _isStartPickerOpen = !_isStartPickerOpen;
        if (_isStartPickerOpen) _isEndPickerOpen = false;
      }),
      onEndPickerToggled: () => setState(() {
        _isEndPickerOpen = !_isEndPickerOpen;
        if (_isEndPickerOpen) _isStartPickerOpen = false;
      }),
      onStartPicked: (dt) {
        setState(() {
          _startTime = dt;
          // 입실이 퇴실과 같거나 이후면 퇴실을 1시간/1일 뒤로 조정
          if (!_endTime.isAfter(dt)) {
            _endTime = pushedReservationEnd(dt, isAllDay: _isAllDay);
          }
        });
        _recalculatePrice();
      },
      // 종일 이벤트: 사용자가 선택한 날짜에 +1일하여 iCal 관례(exclusive) 유지
      onEndPicked: (dt) {
        final newEnd = _isAllDay ? dt.addCalendarDays(1) : dt;
        setState(() {
          _endTime = newEnd;
          // 퇴실이 입실과 같거나 이전이면 입실을 퇴실 1시간/1일 앞으로 밀어냄
          if (!newEnd.isAfter(_startTime)) {
            _startTime = pushedReservationStart(newEnd, isAllDay: _isAllDay);
          }
        });
        _recalculatePrice();
      },
    );
  }

  // ── 섹션 4: 결제 정보 ────────────────────────────────────────────────────

  Widget _buildSection4(TextTheme textTheme) {
    final holidayNote = holidayPriceNote(
      priceSetting: _priceSetting,
      start: _startTime,
      end: _endTime,
      isAllDay: _isAllDay,
      isHoliday: _isHoliday,
      holidays: ref.watch(holidayCalendarControllerProvider),
    );
    return GroupedFormContainer(
      footer: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: horizontalPadding,
          top: 8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (holidayNote != null) HolidayPriceNoteText(holidayNote),
            Text(
              '할인인 경우 -[값]을 입력해 주세요 (예: -2,000)',
              style: textTheme.labelMedium?.copyWith(
                color: context.secondaryLabel,
              ),
            ),
          ],
        ),
      ),
      children: [
        TitlePopupButton<ReservationPlatform>(
          title: '예약 플랫폼',
          selectedValue: _platform,
          items: ReservationPlatform.values,
          itemLabelBuilder: (p) => p.displayName,
          onSelected: (p) => setState(() => _platform = p),
        ),
        TitlePopupButton<PaymentMethod>(
          title: '결제 방식',
          selectedValue: _paymentMethod,
          items: PaymentMethod.values,
          itemLabelBuilder: (m) => m.displayName,
          onSelected: (m) => setState(() => _paymentMethod = m),
        ),
        TitleNavigationButton(
          title: '요금',
          content: _calculatedPrice.formattedPrice,
          useTabularFigures: true,
          onPressed: _onPricePressed,
        ),
        ReservationAdjustmentField(controller: _adjustmentController),
      ],
    );
  }
}

// ── show 함수 ──────────────────────────────────────────────────────────────

/// 예약 생성 모달 표시.
///
/// 편집 모드로 시작하며, 저장 탭 시 [onSaved]를 통해 생성할 [Reservation]을 전달받는다.
Future<void> showReservationCreateModal(
  BuildContext context,
  Reservation initialReservation, {
  List<StoreSummary>? availableStores,
  List<SpaceOption>? initialSpaceOptions,
  required ReservationCreatedCallback onSaved,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    barrierColor: modalBarrierColor,
    builder: (ctx) => LayoutBuilder(
      builder: (_, constraints) => ReservationCreateModal(
        initialReservation: initialReservation,
        availableStores: availableStores,
        initialSpaceOptions: initialSpaceOptions,
        onSaved: onSaved,
        maxAvailableHeight: constraints.maxHeight,
      ),
    ),
  );
}
