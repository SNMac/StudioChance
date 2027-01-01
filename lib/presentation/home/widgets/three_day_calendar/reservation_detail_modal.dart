import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/router/router_path.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/holiday_calendar.dart';
import 'package:studio_chance/domain/entities/price_setting.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/entities/store_summary.dart';
import 'package:studio_chance/common/enums/payment_method.dart';
import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/presentation/commons/extensions/context_route.dart';
import 'package:studio_chance/presentation/commons/store_input/store_edit_launcher.dart';
import 'package:studio_chance/presentation/commons/widgets/loading_overlay.dart';
import 'package:studio_chance/presentation/commons/widgets/store_deletion_notice.dart';
import 'package:studio_chance/presentation/commons/extensions/store_deletion_formatter.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/consent_controller.dart';
import 'package:studio_chance/presentation/providers/server_clock_offset_provider.dart';
import 'package:studio_chance/presentation/colors.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/phone_formatter.dart';
import 'package:studio_chance/presentation/commons/extensions/store_color_extensions.dart';
import 'package:studio_chance/presentation/commons/extensions/price_formatter.dart';
import 'package:studio_chance/presentation/commons/extensions/time_formatter.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/app_bar_action_button.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/modal_app_bar.dart';
import 'package:studio_chance/presentation/home/widgets/reservation_overlap_dialog.dart';
import 'package:studio_chance/presentation/home/widgets/screenshot_consent.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/holiday_price_note.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/price_breakdown_sheet.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_status_icon.dart';
import 'package:studio_chance/presentation/providers/holiday_calendar_controller.dart';
import 'package:studio_chance/presentation/providers/home_reservation_actions_controller.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/memo_text_field.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_date_time_button.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/text_action_button.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_navigation_button.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_popup_button.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_switch_button.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_text_field.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_text_label.dart';
import 'package:studio_chance/presentation/commons/widgets/modal_grabber.dart';
import 'package:studio_chance/presentation/commons/widgets/safe_area_with_padding.dart';
import 'package:studio_chance/common/exceptions/app_exception.dart';
import 'package:studio_chance/domain/entities/reservation_ocr_result.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/image_preview_page.dart';
import 'package:studio_chance/presentation/providers/reservation_ocr_controller.dart';

/// 예약 수정 완료 콜백.
///
/// [original]은 고치기 전 예약이다. 다른 멤버가 먼저 고쳤는지 확인하는 기준이며, [updated]와
/// 점포가 다르면 예약을 옮긴다.
/// [applyCurrentPrice]가 true면 사용자가 '현재 요금 적용'을 눌렀다는 뜻이다.
/// [allowOverlap]이 true면 사용자가 시간이 겹치는 예약이 있어도 저장하기로 했다는 뜻이다.
/// 실제로 저장한 예약을 돌려주고, 저장하지 못했으면 null을 돌려준다. 요금은 저장할 때 다시
/// 계산하므로 [updated]와 다를 수 있다. 실패를 사용자에게 알리는 것은 호출한 쪽이 한다. 겹치는
/// 예약이 있다는 것만 모달이 직접 묻는다.
typedef ReservationSavedCallback = Future<Reservation?> Function(
  Reservation updated, {
  required Reservation original,
  required bool applyCurrentPrice,
  required bool allowOverlap,
});

/// 예약 확인 모달 (읽기 전용 ↔ 편집 모드 인라인 전환).
///
/// - 읽기 전용: 모든 필드 표시 전용, AppBar에 '편집' 버튼. 요금은 다시 계산하지 않고 저장된
///   금액을 보여준다 — 입금 안내문·통계와 같아야 한다
/// - 편집 모드: 필드 편집 가능, '완료' 탭 시 [onSaved]가 성공하면 읽기 전용 복귀
class ReservationDetailModal extends ConsumerStatefulWidget {
  const ReservationDetailModal({
    super.key,
    required this.reservation,
    required this.onSaved,
    required this.onDeleted,
    required this.maxAvailableHeight,
    this.availableStores,
    this.initialSpaceOptions,
  });

  final Reservation reservation;

  /// 완료 탭 시 수정된 Reservation을 전달하는 콜백.
  final ReservationSavedCallback onSaved;

  /// 삭제 확인 시 호출되는 콜백. 마지막으로 저장된 예약을 전달한다
  /// (모달을 연 채 점포를 옮겼다면 [reservation]과 점포가 다르다).
  /// 삭제에 성공했는지를 돌려주며, 성공하면 모달을 닫는다.
  final Future<bool> Function(Reservation) onDeleted;

  final double maxAvailableHeight;

  /// 예약 점포 선택 팝업에 표시할 점포 목록.
  /// null이면 [reservation.storeSummary] 단일 항목으로 fallback.
  /// TODO: 실제 데이터 연결 시 Home Provider에서 전달.
  final List<StoreSummary>? availableStores;

  /// 모달 진입 전 미리 조회된 공간 옵션. non-null이면 내부 fetch를 생략한다.
  final List<SpaceOption>? initialSpaceOptions;

  @override
  ConsumerState<ReservationDetailModal> createState() =>
      _ReservationDetailModalState();
}

class _ReservationDetailModalState extends ConsumerState<ReservationDetailModal>
    with SingleTickerProviderStateMixin, StoreEditLauncher {
  // ── 모드 상태 ─────────────────────────────────────────────────────────────
  bool _isEditing = false;

  /// 이미지를 확정한 뒤 분석을 시작하기 전까지 공간 옵션을 조회하는 중인지.
  /// 분석 상태는 아직 로딩이 아니라서 따로 기억해 자동 입력 버튼을 끈다
  bool _isPreparingOcr = false;

  // ── 시트 애니메이션 ───────────────────────────────────────────────────────
  late final AnimationController _sheetController;
  double _grabberDragStartSize = _kModalInitialSize;
  double _grabberDragStartY = 0;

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

  // ── 스크롤 컨트롤러 ──────────────────────────────────────────────────────
  //
  // 모드별 독립 ScrollController + Stack + Offstage
  //   - 두 ScrollView가 항상 트리에 존재 → 각자의 ScrollPosition 보존
  //   - Offstage(offstage: true): layout은 유지, paint/hit-test 제외
  //   - 전환 전 _syncScrollPosition()으로 오프셋 수동 동기화
  late final ScrollController _ownReadOnlyController;
  ScrollController get _readOnlyController => _ownReadOnlyController;
  late final ScrollController _editController;

  // ── 텍스트 컨트롤러 ──────────────────────────────────────────────────────
  late final TextEditingController _nameController;
  late final TextEditingController _headCountController;
  late final TextEditingController _phoneController;
  late final TextEditingController _memoController;
  late final TextEditingController _adjustmentController;
  late final FocusNode _adjustmentFocusNode;

  // ── 공간 옵션 / 가격 설정 ──────────────────────────────────────────────────
  List<SpaceOption>? _spaceOptions;

  /// 공간 목록을 받지 못했는지 — 받는 중에도 [_spaceOptions]가 null이라 따로 기억한다
  bool _spaceOptionsLoadFailed = false;
  String? _spaceOptionId;

  /// 편집 중인 값으로 계산한 요금. 읽기 전용 화면은 이 값이 아니라 [_saved]의 요금을 보여준다
  int _calculatedPrice = 0;

  /// 마지막으로 저장된 예약. 저장된 요금표 판단, 편집 취소 시 복원, 다른 멤버가 먼저 고쳤는지
  /// 확인하는 기준이다.
  /// 모달을 연 채 저장하면 [widget.reservation]과 달라진다.
  late Reservation _saved;

  /// 사용자가 '현재 요금 적용'을 눌렀는지 여부
  bool _applyCurrentPrice = false;
  String? _pendingSpaceNameFromOcr;

  /// 자동 입력이 읽지 못해 사용자가 직접 확인해야 하는 항목. 공간 목록을 받으면 알린다
  List<String> _pendingOcrUnmatched = const [];

  // ── 방문 횟수 ─────────────────────────────────────────────────────────────
  int _reservationCount = 1;

  // ── 유효성 ───────────────────────────────────────────────────────────────
  bool get _isValid {
    final headCount = int.tryParse(_headCountController.text) ?? 0;
    return _nameController.text.trim().isNotEmpty &&
        headCount > 0 &&
        _phoneController.text.trim().isNotEmpty &&
        (_isAllDay || _startTime.isBefore(_endTime)) &&
        // 공간 목록을 받기 전에 저장하면 고르지 않은 공간의 예약이 된다
        (_spaceOptions?.isNotEmpty ?? false);
  }

  List<StoreSummary> get _availableStores =>
      widget.availableStores ?? [widget.reservation.storeSummary];

  /// 현재 사용자가 이 예약의 점포에서 예약을 고칠 수 있는지 (관리자·스태프, 삭제 예정 아님)
  bool get _canEdit {
    final storeId = _saved.storeSummary.id;
    return ref.watch(
      currentUserProvider.select(
        (u) => u.value?.storeInfoOf(storeId)?.canWriteReservations ?? false,
      ),
    );
  }

  /// 이 예약의 점포가 삭제 예정이면 완전히 지워지는 시각 (ADR-0007)
  DateTime? get _storeDeletionDeadline {
    final storeId = _saved.storeSummary.id;
    return ref.watch(
      currentUserProvider.select(
        (u) => u.value?.storeInfoOf(storeId)?.deletionDeadline,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _sheetController = AnimationController(
      vsync: this,
      value: _kModalInitialSize,
      lowerBound: _kModalInitialSize,
      upperBound: _kModalMaxSize,
    );
    _ownReadOnlyController = ScrollController();
    _editController = ScrollController();
    _adjustmentFocusNode = FocusNode();
    _adjustmentFocusNode.addListener(_onAdjustmentFocusChanged);
    _saved = widget.reservation;
    _initFields(widget.reservation);
    _spaceOptionId = widget.reservation.spaceOptionId;
    final preloaded = widget.initialSpaceOptions;
    if (preloaded != null) {
      _spaceOptions = preloaded;
      _spaceOptionsLoadFailed = preloaded.isEmpty;
      if (preloaded.isNotEmpty && _spaceOptionId == null) {
        _spaceOptionId = preloaded.first.id;
      }
      // initState에서 직접 계산 (setState 호출 불가)
      _calculatedPrice =
          _priceWith(_effectivePriceSetting, _holidayChecker) ??
          _calculatedPrice;
    } else {
      _loadSpaceOptions(widget.reservation.storeSummary.id);
    }
    _loadReservationCount();
    // 앱을 켜둔 사이 공휴일 달력이 바뀌었을 수 있으므로 모달을 열 때 다시 조회한다
    ref
        .read(holidayCalendarControllerProvider.notifier)
        .refreshYears(_editedForPricing.pricedYears);
  }

  @override
  void dispose() {
    _sheetController.dispose();
    _ownReadOnlyController.dispose();
    _editController.dispose();
    _adjustmentFocusNode.dispose();
    _nameController.dispose();
    _headCountController.dispose();
    _phoneController.dispose();
    _memoController.dispose();
    _adjustmentController.dispose();
    super.dispose();
  }

  // ── 초기화/리셋 ──────────────────────────────────────────────────────────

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
    _calculatedPrice = r.calculatedPrice;
    _adjustmentController = TextEditingController(
      text: r.priceAdjustment != 0 ? r.priceAdjustment.formattedPrice : '',
    );
  }

  void _resetFields() {
    final r = _saved;
    final storeChanged = _storeSummary.id != r.storeSummary.id;
    _applyCurrentPrice = false;
    _pendingSpaceNameFromOcr = null;
    _pendingOcrUnmatched = const [];
    _storeSummary = r.storeSummary;
    _status = r.status;
    _isAllDay = r.isAllDay;
    _startTime = r.startTime;
    _endTime = r.endTime;
    _platform = r.platform;
    _paymentMethod = r.paymentMethod;

    _nameController.text = r.customerName;
    _headCountController.text = r.headCount > 0 ? r.headCount.toString() : '';
    _phoneController.text = r.customerPhone.formattedPhone;
    _memoController.text = r.memo;
    _calculatedPrice = r.calculatedPrice;
    _adjustmentController.text = r.priceAdjustment != 0
        ? r.priceAdjustment.formattedPrice
        : '';
    _spaceOptionId = r.spaceOptionId;

    // 모달을 열 때와 같은 규칙으로 가격을 맞춘다 — 그대로 두면 화면 가격과 저장 가격이 어긋난다
    if (storeChanged) {
      // 다른 점포의 공간 목록이 남아 있으므로 원래 점포 것으로 다시 불러온 뒤 재계산
      _spaceOptions = null;
      _spaceOptionsLoadFailed = false;
      _loadSpaceOptions(r.storeSummary.id);
      return;
    }
    final spaces = _spaceOptions;
    if (spaces != null && spaces.isNotEmpty) _spaceOptionId ??= spaces.first.id;
    _calculatedPrice =
        _priceWith(_effectivePriceSetting, _holidayChecker) ??
        r.calculatedPrice;
  }

  void _onStoreSelected(StoreSummary store) {
    if (store.id == _storeSummary.id) return;
    // 점포를 바꾸면 공간·요금이 초기화되고 저장 시 예약 문서가 새 점포로 옮겨지므로 확인을 받는다
    showCustomAlertDialog(
      context: context,
      title: '예약 점포 변경',
      // 어느 점포로 바꾸는지 분명하도록 점포명만 강조한다
      contentSpans: [
        TextSpan(
          text: store.displayName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const TextSpan(
          text:
              '(으)로 변경하면 공간 선택이 초기화되고 '
              '해당 점포의 현재 요금이 적용됩니다.',
        ),
      ],
      confirmText: '변경',
      onConfirmAfterPop: () {
        if (!mounted) return;
        setState(() {
          _storeSummary = store;
          _spaceOptions = null;
          _spaceOptionsLoadFailed = false;
          _spaceOptionId = null;
        });
        // 이전 점포의 공간 이름이다
        _pendingSpaceNameFromOcr = null;
        _loadSpaceOptions(store.id);
      },
    );
  }

  void _onAdjustmentFocusChanged() {
    final raw = _adjustmentController.text.replaceAll('원', '');
    if (_adjustmentFocusNode.hasFocus) {
      _adjustmentController.value = TextEditingValue(
        text: raw,
        selection: TextSelection.collapsed(offset: raw.length),
      );
    } else {
      final price = int.tryParse(raw.replaceAll(',', ''));
      if (price != null && price != 0) {
        final formatted = price.formattedPrice;
        _adjustmentController.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
    }
  }

  // ── 스크롤 위치 동기화 ────────────────────────────────────────────────────

  /// 모드 전환 전 비활성 뷰의 오프셋을 활성 뷰에 맞춰 동기화한다.
  /// setState() 호출 전에 실행해야 한다.
  void _syncScrollPosition({required bool toEdit}) {
    final from = toEdit ? _readOnlyController : _editController;
    final to = toEdit ? _editController : _readOnlyController;
    if (!from.hasClients || !to.hasClients) return;
    if (!from.position.haveDimensions || !to.position.haveDimensions) return;
    to.jumpTo(from.offset.clamp(0.0, to.position.maxScrollExtent));
  }

  // ── 가격 계산 ─────────────────────────────────────────────────────────────

  void _loadSpaceOptions(String storeId) {
    ref
        .read(homeReservationActionsControllerProvider.notifier)
        .getStoreSpaceOptions(storeId)
        .then((spaces) {
          // 받는 사이 점포를 바꿨으면 버린다 — 새 점포의 예약에 이전 점포의 공간이 들어간다
          if (!mounted || _storeSummary.id != storeId) return;
          final loaded = spaces ?? const [];
          setState(() {
            _spaceOptions = spaces;
            _spaceOptionsLoadFailed = loaded.isEmpty;
            if (loaded.isNotEmpty) _spaceOptionId ??= loaded.first.id;
          });
          if (loaded.isEmpty) {
            _recalculatePrice();
          } else {
            _finishOcr(loaded);
          }
        });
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
    _showOcrUnmatchedAlert(unmatched);
  }

  /// 공간 목록을 받지 못하면 저장할 수 없다. 창을 닫으면 입력한 내용이 사라지므로 여기서 다시 받는다
  void _reloadSpaceOptions() {
    setState(() => _spaceOptionsLoadFailed = false);
    _loadSpaceOptions(_storeSummary.id);
  }

  void _loadReservationCount({String? customerName, String? customerPhone}) {
    final r = _saved;
    ref
        .read(homeReservationActionsControllerProvider.notifier)
        .getReservationCountByCustomer(
          storeId: _storeSummary.id,
          customerName: customerName ?? r.customerName,
          customerPhone: customerPhone ?? r.customerPhone,
        )
        .then((count) {
          if (!mounted) return;
          setState(() => _reservationCount = count);
        });
  }

  /// 선택된 공간의 점포 현재 요금표. 공간 목록을 아직 못 불러왔으면 null.
  PriceSetting? get _currentPriceSetting {
    final spaces = _spaceOptions;
    if (spaces == null || spaces.isEmpty) return null;
    final space =
        spaces.where((s) => s.id == _spaceOptionId).firstOrNull ?? spaces.first;
    return space.priceSetting;
  }

  /// 저장된 요금표로 계산하는지 여부 — ReservationUseCase.updateReservation과 같은 규칙
  bool get _usesSavedPriceSetting =>
      !_applyCurrentPrice &&
      _saved.keepsPriceSettingFor(
        _saved.copyWith(
          storeSummary: _storeSummary,
          spaceOptionId: _spaceOptionId,
        ),
      );

  PriceSetting? get _effectivePriceSetting =>
      _usesSavedPriceSetting ? _saved.priceSetting : _currentPriceSetting;

  /// 편집 중인 값 중 가격 계산에 영향을 주는 것만 반영한 예약 — 스냅샷 규칙 판단용
  Reservation get _editedForPricing => _saved.copyWith(
    storeSummary: _storeSummary,
    spaceOptionId: _spaceOptionId,
    isAllDay: _isAllDay,
    startTime: _startTime,
    endTime: _endTime,
  );

  HolidayCalendar get _currentHolidays =>
      ref.read(holidayCalendarControllerProvider).calendar;

  /// 현재 공휴일 달력으로만 판정. 모르는 연도는 공휴일이 아닌 것으로 본다.
  bool _currentHolidayChecker(DateTime date) =>
      _currentHolidays.isHolidayForPricing(date);

  /// 공휴일 스냅샷으로 판정하는 날짜 키들. '현재 요금 적용'을 눌렀으면 없다.
  Set<String> get _holidaySnapshotKeys => _applyCurrentPrice
      ? const {}
      : _saved.holidaySnapshotKeysFor(_editedForPricing);

  /// 가격 계산에 쓸 공휴일 판정 — ReservationUseCase.updateReservation과 같은 규칙 (ADR-0003)
  bool Function(DateTime date) get _holidayChecker => _applyCurrentPrice
      ? _currentHolidayChecker
      : _saved.holidayCheckerFor(_editedForPricing, _currentHolidays);

  /// 저장된 요금표나 공휴일 판정이 현재와 다를 때만 현재 요금 적용을 제안한다.
  bool get _canApplyCurrentPrice {
    final current = _currentPriceSetting;
    return _usesSavedPriceSetting &&
        current != null &&
        (current != _saved.priceSetting ||
            _saved.holidaysDifferFromCurrent(
              _editedForPricing,
              _currentHolidays,
            ));
  }

  /// '현재 요금 적용' 버튼에 표시할 현재 요금. 버튼을 보여주지 않을 때는 null.
  int? get _applicableCurrentPrice => _canApplyCurrentPrice
      ? _priceWith(_currentPriceSetting, _currentHolidayChecker)
      : null;

  int? _priceWith(
    PriceSetting? priceSetting,
    bool Function(DateTime date) isHoliday,
  ) {
    return priceSetting?.calculatePrice(
      start: _startTime,
      end: _endTime,
      headCount: int.tryParse(_headCountController.text) ?? 0,
      isAllDay: _isAllDay,
      isHoliday: isHoliday,
    );
  }

  /// 편집 중인 날짜의 연도 공휴일 달력을 불러온다 — 도착하면 build의 listen이 다시 계산한다
  void _ensureHolidayYears() {
    ref
        .read(holidayCalendarControllerProvider.notifier)
        .ensureYears(_editedForPricing.pricedYears);
  }

  void _recalculatePrice() {
    _ensureHolidayYears();
    final price = _priceWith(_effectivePriceSetting, _holidayChecker);
    if (price == null) return;
    setState(() => _calculatedPrice = price);
  }

  void _onApplyCurrentPricePressed() {
    // _recalculatePrice의 setState가 함께 반영한다
    _applyCurrentPrice = true;
    _recalculatePrice();
  }

  /// 읽기 전용 화면의 요금 계산 내역 시트 — 저장된 요금의 내역
  void _onSavedPricePressed() {
    showPriceBreakdownSheet(
      context,
      breakdown: _saved.savedPriceBreakdown,
      basis: PriceBreakdownBasis.saved,
      unavailableReason: PriceBreakdownUnavailableReason.notReproducible,
      calculatedPrice: _saved.calculatedPrice,
      adjustment: _saved.priceAdjustment,
      holidayNamesOf: _currentHolidays.namesOn,
      onOpenPriceSetting: canEditStore(_saved.storeSummary.id)
          ? _openPriceSetting
          : null,
    );
  }

  /// 편집 화면의 요금 계산 내역 시트 — 화면 가격과 같은 요금표·공휴일 판정으로 내역을 만든다
  void _onPricePressed() {
    final spaces = _spaceOptions;
    showPriceBreakdownSheet(
      context,
      breakdown: _effectivePriceSetting?.breakdownPrice(
        start: _startTime,
        end: _endTime,
        headCount: int.tryParse(_headCountController.text) ?? 0,
        isAllDay: _isAllDay,
        isHoliday: _holidayChecker,
      ),
      basis: _usesSavedPriceSetting
          ? PriceBreakdownBasis.saved
          : PriceBreakdownBasis.current,
      // 공간 목록이 null이면 아직 불러오는 중이거나 실패한 것이다
      unavailableReason: spaces != null && spaces.isEmpty
          ? PriceBreakdownUnavailableReason.noSpacePrice
          : PriceBreakdownUnavailableReason.notLoaded,
      calculatedPrice: _calculatedPrice,
      adjustment:
          int.tryParse(
            _adjustmentController.text.replaceAll(',', '').replaceAll('원', ''),
          ) ??
          0,
      holidayNamesOf: _currentHolidays.namesOn,
      onOpenPriceSetting: canEditStore(_storeSummary.id)
          ? _openPriceSetting
          : null,
    );
  }

  /// 모달을 연 채 그 위에 점포 요금 설정을 연다. 저장하고 돌아오면 공간 목록을 다시 불러온다.
  /// 저장된 요금표를 쓰는 예약은 가격이 그대로이고 '현재 요금 적용'으로 새 요금을 고른다 (D12)
  Future<void> _openPriceSetting() async {
    final storeId = _storeSummary.id;
    final saved = await openStoreEdit(storeId, spaceOptionId: _spaceOptionId);
    if (!saved || !mounted || _storeSummary.id != storeId) return;
    _loadSpaceOptions(storeId);
  }

  void _showOcrUnmatchedAlert(List<String> unmatched) {
    if (unmatched.isEmpty || !mounted) return;
    showCustomAlertDialog(
      context: context,
      title: '자동 입력 확인 필요',
      content: '다음 항목을 직접 확인해 주세요:\n${unmatched.join(', ')}',
      showCancel: false,
      waitsForTab: true,
    );
  }

  void _applyOcrResult(ReservationOcrResult result) {
    final unmatched = <String>[];
    final startTime = result.bookableStartTime;
    final isAllDay = result.isAllDay ?? _isAllDay;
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
        unmatched.add('예약자명');
      }
      if (result.customerPhone != null) {
        _phoneController.text = result.customerPhone!.formattedPhone;
      } else {
        unmatched.add('연락처');
      }
      if (result.headCount != null) {
        _headCountController.text = result.headCount.toString();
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
      if (result.platform != null) _platform = result.platform!;
      if (result.memo != null) {
        // 직접 입력할 때와 같은 글자 수까지만 넣는다
        _memoController.text = result.memo!.characters
            .take(maxMemoCharCount)
            .toString();
      }
    });

    final ocrStoreName = result.storeName;
    StoreSummary? changedStore;
    if (ocrStoreName != null && _availableStores.length > 1) {
      // 동일 이름 점포가 2개 이상이면 어느 쪽인지 특정할 수 없으므로 모호한 매칭으로 처리
      final candidates = _availableStores
          .where((s) => s.name == ocrStoreName)
          .toList();
      final matchedStore = candidates.length == 1 ? candidates.first : null;
      if (matchedStore == null) {
        unmatched.add('점포');
      } else if (matchedStore.id != _storeSummary.id) {
        // 저장하면 예약이 새 점포로 옮겨지는데 직접 고를 때처럼 묻지 않으므로 확인하라고 알린다
        unmatched.add('점포');
        changedStore = matchedStore;
        setState(() {
          _storeSummary = matchedStore;
          _spaceOptions = null;
          _spaceOptionsLoadFailed = false;
          _spaceOptionId = null;
        });
      }
    }

    _pendingSpaceNameFromOcr = result.spaceName;
    _pendingOcrUnmatched = unmatched;
    final spaces = _spaceOptions;
    if (changedStore != null) {
      _loadSpaceOptions(changedStore.id);
    } else if (_spaceOptionsLoadFailed) {
      _reloadSpaceOptions();
    } else if (spaces != null) {
      _finishOcr(spaces);
    }
    // 이미 받는 중이면 도착할 때 _loadSpaceOptions가 마친다
  }

  // ── 액션 ─────────────────────────────────────────────────────────────────

  void _dismissModal() {
    Navigator.pop(context);
  }

  void _onCancelPressed() {
    if (_isEditing) {
      // 편집 중 취소 → 변경 내용 폐기 + 읽기 전용 복귀
      ref.read(reservationOcrControllerProvider.notifier).cancel();
      _resetFields();
      _syncScrollPosition(toEdit: false);
      setState(() {
        _isEditing = false;
        _isStartPickerOpen = false;
        _isEndPickerOpen = false;
      });
    } else {
      // 읽기 전용 중 취소 → 모달 닫기
      _dismissModal();
    }
  }

  Future<void> _onComplete() async {
    FocusScope.of(context).unfocus();
    final calculatedPrice = _calculatedPrice;
    final priceAdjustment =
        int.tryParse(
          _adjustmentController.text.replaceAll(',', '').replaceAll('원', ''),
        ) ??
        0;

    final updated = _saved.copyWith(
      storeSummary: _storeSummary,
      status: _status,
      customerName: _nameController.text.trim(),
      headCount: int.tryParse(_headCountController.text) ?? 0,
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
      priceSetting: _effectivePriceSetting ?? _saved.priceSetting,
    );
    final usedCurrentPrice = !_usesSavedPriceSetting;
    Reservation? result;
    await saveConfirmingOverlap(context, ref, ({required allowOverlap}) async {
      result = await widget.onSaved(
        updated,
        original: _saved,
        applyCurrentPrice: _applyCurrentPrice,
        allowOverlap: allowOverlap,
      );
      return result != null;
    });
    // 오프라인 등으로 실패하면 고친 내용을 잃지 않도록 편집 모드에 머문다
    final saved = result;
    if (saved == null || !mounted) return;

    // 방문 횟수는 저장이 끝난 뒤 다시 센다 — 점포를 옮긴 경우 저장 전에는 새 점포에 문서가 없어 0이 된다
    _loadReservationCount(
      customerName: saved.customerName,
      customerPhone: saved.customerPhone,
    );
    _saved = saved;
    _applyCurrentPrice = false;
    _syncScrollPosition(toEdit: false);
    setState(() {
      _calculatedPrice = saved.calculatedPrice;
      _isEditing = false;
      _isStartPickerOpen = false;
      _isEndPickerOpen = false;
    });
    // 창을 연 뒤 점포 요금이 바뀌었다. 그대로 두면 다시 편집할 때 옛 요금을 현재 요금으로 제안한다
    if (usedCurrentPrice && saved.priceSetting != _currentPriceSetting) {
      _reloadSpaceOptions();
    }
  }

  void _onDeletePressed() {
    showCustomAlertDialog(
      context: context,
      title: '예약 삭제',
      content: '이 예약을 삭제하시겠습니까?\n삭제된 예약은 복구할 수 없습니다.',
      confirmText: '삭제',
      isDestructive: true,
      onConfirmAfterPop: _delete,
    );
  }

  Future<void> _delete() async {
    final succeeded = await widget.onDeleted(_saved);
    // 지우는 동안 알림을 눌러 다른 탭으로 갔어도 닫는다. 그래서 다른 탭까지 보는
    // isCurrentScreen이 아니라 이 탭에서 맨 위인지만 본다
    if (succeeded && mounted && (ModalRoute.isCurrentOf(context) ?? false)) {
      _dismissModal();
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
    final textTheme = Theme.of(context).textTheme;

    // 공휴일 달력이 도착하거나 바뀌면 가격을 다시 계산한다
    ref.listen(
      holidayCalendarControllerProvider.select((s) => s.calendar),
      (_, _) => _recalculatePrice(),
    );
    final isSaving = ref.watch(
      homeReservationActionsControllerProvider.select((s) => s.isLoading),
    );
    final isReadingScreenshot = _watchIsReadingScreenshot();
    final isSavingConsent = ref.watch(
      consentControllerProvider.select((s) => s.isLoading),
    );
    ref.listen(reservationOcrControllerProvider, (_, next) {
      // 편집을 취소한 뒤 도착한 결과를 넣으면 읽기 전용 화면이 저장된 예약과 달라진다
      if (!mounted || !_isEditing) return;
      next.whenOrNull(
        data: (result) {
          if (result != null) _applyOcrResult(result);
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

    return PopScope(
      canPop: !isSaving,
      child: AnimatedBuilder(
        animation: _sheetController,
        builder: (ctx, child) => SizedBox(
          height: widget.maxAvailableHeight * _sheetController.value,
          child: child,
        ),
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
                  // 그라버·앱바 영역 드래그 → 시트 높이 직접 제어.
                  // Listener(raw pointer)로 제스처 아레나 완전 우회.
                  Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerDown: (event) {
                      _grabberDragStartSize = _sheetController.value;
                      _grabberDragStartY = event.position.dy;
                    },
                    onPointerMove: (event) {
                      if (_isEditing) return;
                      final delta = -event.delta.dy / widget.maxAvailableHeight;
                      _sheetController.value = (_sheetController.value + delta)
                          .clamp(_kModalInitialSize, _kModalMaxSize);
                    },
                    onPointerUp: (event) {
                      if (_isEditing) return;
                      final totalDy = event.position.dy - _grabberDragStartY;
                      if (totalDy.abs() < 10) return;
                      if (totalDy > 30) {
                        if (_grabberDragStartSize <=
                            _kModalInitialSize + 0.05) {
                          _dismissModal();
                        } else {
                          _sheetController.animateTo(
                            _kModalInitialSize,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                          );
                        }
                      } else if (totalDy < -30) {
                        _sheetController.animateTo(
                          _kModalMaxSize,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        );
                      } else {
                        const mid = (_kModalInitialSize + _kModalMaxSize) / 2;
                        _sheetController.animateTo(
                          _sheetController.value >= mid
                              ? _kModalMaxSize
                              : _kModalInitialSize,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        );
                      }
                    },
                    onPointerCancel: (_) {
                      if (_isEditing) return;
                      const mid = (_kModalInitialSize + _kModalMaxSize) / 2;
                      _sheetController.animateTo(
                        _sheetController.value >= mid
                            ? _kModalMaxSize
                            : _kModalInitialSize,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                      );
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Opacity(
                          opacity: _isEditing ? 0.0 : 1.0,
                          child: const ModalGrabber(),
                        ),
                        ModalAppBar(
                          title: _isEditing ? '예약 수정' : '예약 정보',
                          leading: AppBarActionButton(
                            label: _isEditing ? '취소' : '닫기',
                            isRegularWeight: true,
                            onPressed: _onCancelPressed,
                          ),
                          actions: [
                            if (_isEditing)
                              AppBarActionButton(
                                label: '완료',
                                onPressed: _isValid && !isReadingScreenshot
                                    ? _onComplete
                                    : null,
                              )
                            else if (_canEdit)
                              AppBarActionButton(
                                label: '편집',
                                onPressed: () {
                                  _sheetController.animateTo(
                                    _kModalMaxSize,
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeOut,
                                  );
                                  _syncScrollPosition(toEdit: true);
                                  setState(() => _isEditing = true);
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      // 편집 모드에서 키보드 높이만큼 스크롤 뷰포트를 줄여
                      // ensureVisible이 키보드 위로 필드를 정확히 스크롤하게 함
                      padding: EdgeInsets.only(
                        bottom: _isEditing
                            ? MediaQuery.of(context).viewInsets.bottom
                            : 0,
                      ),
                      child: _buildScrollArea(textTheme),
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

  // ── 스크롤 영역 ───────────────────────────────────────────────────────────

  // 플랫폼 공통: 독립 ScrollView 두 개 + Stack + Offstage
  // Offstage(offstage: true)는 layout을 유지하므로 ScrollPosition이 보존된다.
  Widget _buildScrollArea(TextTheme textTheme) {
    return Stack(
      children: [
        Positioned.fill(
          child: Offstage(
            offstage: _isEditing,
            child: SingleChildScrollView(
              controller: _readOnlyController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
              child: _buildReadOnlyBody(textTheme),
            ),
          ),
        ),
        Positioned.fill(
          child: Offstage(
            offstage: !_isEditing,
            child: SingleChildScrollView(
              controller: _editController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: _buildEditBody(textTheme),
            ),
          ),
        ),
      ],
    );
  }

  // ── 읽기 전용 본문 ────────────────────────────────────────────────────────

  Widget _buildReadOnlyBody(TextTheme textTheme) {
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
          if (_storeDeletionDeadline case final deadline?)
            StoreDeletionNotice(
              title:
                  '점포가 ${deadline.remainingUntilDeletion(serverCorrectedNow(ref))} 삭제됩니다',
              message: '관리자가 점포를 복구하기 전까지 예약을 추가하거나 고칠 수 없습니다.',
            ),
          _buildSection1ReadOnly(),
          _buildSection2ReadOnly(),
          _buildSection3ReadOnly(),
          _buildSection4ReadOnly(),
          _buildSection5(textTheme),
        ],
      ),
    );
  }

  // ── 편집 본문 ─────────────────────────────────────────────────────────────

  /// 스크린샷 자동 입력을 준비하거나 분석하는 중인지. 저장·삭제하는 도중에 동의 창이나 결과 알림이
  /// 예약 창 위에 뜨면 예약 창 대신 그 창이 닫히므로, 그동안 저장·삭제를 막는다
  bool _watchIsReadingScreenshot() =>
      ref.watch(reservationOcrControllerProvider.select((s) => s.isLoading)) ||
      _isPreparingOcr;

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
      _availableStores.map((s) => notifier.getStoreSpaceOptions(s.id)),
    );
    // 조회하는 사이 편집을 취소했으면 스크린샷을 보내지 않는다
    if (!mounted || !_isEditing) return;

    // 점포명이 프롬프트의 매칭 키이므로, 이름이 중복되면 목록 전달 자체를 생략
    final storeNames = _availableStores.map((s) => s.name).toList();
    final hasDuplicateStoreNames =
        storeNames.toSet().length != storeNames.length;

    final storeSpaceMap = <String, List<String>>{};
    if (!hasDuplicateStoreNames) {
      for (var i = 0; i < _availableStores.length; i++) {
        final spaces = allSpaceOptions[i];
        if (spaces != null && spaces.isNotEmpty) {
          storeSpaceMap[_availableStores[i].name] = spaces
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

  Widget _buildOcrButton() {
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

  Widget _buildEditBody(TextTheme textTheme) {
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
          _buildOcrButton(),
          _buildSection1Edit(),
          _buildSection2Edit(),
          _buildSection3Edit(),
          _buildSection4Edit(textTheme),
          if (_applicableCurrentPrice case final currentPrice?)
            GroupedFormContainer(
              children: [
                TextActionButton(
                  title: '현재 요금 적용 (${currentPrice.formattedPrice})',
                  onPressed: _onApplyCurrentPricePressed,
                ),
              ],
            ),
          GroupedFormContainer(
            children: [
              TextActionButton(
                title: '예약 삭제',
                isDestructive: true,
                onPressed: _watchIsReadingScreenshot()
                    ? null
                    : _onDeletePressed,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── 섹션 1: 기본 정보 ────────────────────────────────────────────────────

  Widget _buildSection1ReadOnly() {
    final spaceOptions = _spaceOptions;
    final spaceName = spaceOptions != null && spaceOptions.isNotEmpty
        ? (spaceOptions
                  .where((s) => s.id == _spaceOptionId)
                  .firstOrNull
                  ?.name ??
              spaceOptions.first.name)
        : null;
    return GroupedFormContainer(
      children: [
        TitleTextLabel(
          title: '예약 점포',
          content: _storeSummary.displayName,
          leading: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Color(_storeSummary.color.foregroundColorValue),
              shape: BoxShape.circle,
            ),
          ),
        ),
        if (spaceName != null)
          TitleTextLabel(title: '예약 공간', content: spaceName),
        TitleTextLabel(
          title: '예약 상태',
          content: _status.displayName,
          leading: ReservationStatusIcon(
            status: _status,
            size: 16,
            color: context.label,
          ),
        ),
        // 다른 점포로 옮기면 옮긴 사람으로 바뀌므로 마지막 저장값을 보여준다
        TitleTextLabel(title: '작성자', content: _saved.writer.user.displayName),
      ],
    );
  }

  Widget _buildSection1Edit() {
    final spaceOptions = _spaceOptions;
    return GroupedFormContainer(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: horizontalPadding,
          ),
          child: TitlePopupButton<StoreSummary>(
            title: '예약 점포',
            selectedValue: _storeSummary,
            items: _availableStores,
            itemLabelBuilder: (s) => s.displayName,
            itemLeadingBuilder: (s) => Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: Color(s.color.foregroundColorValue),
                shape: BoxShape.circle,
              ),
            ),
            onSelected: _onStoreSelected,
          ),
        ),
        if (spaceOptions != null && spaceOptions.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: horizontalPadding,
            ),
            child: TitlePopupButton<SpaceOption>(
              title: '예약 공간',
              selectedValue:
                  spaceOptions
                      .where((s) => s.id == _spaceOptionId)
                      .firstOrNull ??
                  spaceOptions.first,
              items: spaceOptions,
              itemLabelBuilder: (s) => s.name,
              onSelected: (s) {
                setState(() => _spaceOptionId = s.id);
                _recalculatePrice();
              },
            ),
          )
        else if (_spaceOptionsLoadFailed)
          TitleNavigationButton(
            title: '예약 공간',
            content: '다시 불러오기',
            contentColor: Theme.of(context).colorScheme.primary,
            showChevron: false,
            onPressed: _reloadSpaceOptions,
          ),
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: horizontalPadding,
          ),
          child: TitlePopupButton<ReservationStatus>(
            title: '예약 상태',
            selectedValue: _status,
            items: ReservationStatus.values,
            itemLabelBuilder: (s) => s.displayName,
            itemLeadingBuilder: (s) =>
                ReservationStatusIcon(status: s, size: 16),
            onSelected: (s) => setState(() => _status = s),
          ),
        ),
      ],
    );
  }

  // ── 섹션 2: 예약자 정보 ──────────────────────────────────────────────────

  Widget _buildSection2ReadOnly() {
    return GroupedFormContainer(
      children: [
        TitleTextLabel(title: '예약자명', content: _nameController.text),
        TitleTextLabel(title: '인원', content: _headCountController.text),
        TitleTextLabel(
          title: '연락처',
          content: _phoneController.text, // 이미 하이픈 포맷 적용됨
        ),
        _ReadOnlyMemo(text: _memoController.text),
      ],
    );
  }

  Widget _buildSection2Edit() {
    return GroupedFormContainer(
      children: [
        TitleTextField(
          title: '예약자명',
          controller: _nameController,
          onChanged: (_) => setState(() {}),
          keyboardType: TextInputType.name,
          autocorrect: false,
        ),
        TitleTextField(
          title: '인원',
          controller: _headCountController,
          onChanged: (_) {
            setState(() {});
            _recalculatePrice();
          },
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        TitleTextField(
          title: '연락처',
          controller: _phoneController,
          onChanged: (_) => setState(() {}),
          keyboardType: TextInputType.phone,
          inputFormatters: [PhoneNumberInputFormatter()],
        ),
        MemoTextField(
          placeholder: '메모',
          controller: _memoController,
          maxLength: maxMemoCharCount,
          inputFormatters: [LengthLimitingTextInputFormatter(maxMemoCharCount)],
        ),
      ],
    );
  }

  // ── 섹션 3: 일시 정보 ────────────────────────────────────────────────────

  Widget _buildSection3ReadOnly() {
    // 종일 이벤트는 iCal 관례상 endTime = 다음날 자정(exclusive) → 표시 시 -1일 보정
    final displayEnd = _isAllDay
        ? _endTime.subtract(const Duration(days: 1))
        : _endTime;

    return GroupedFormContainer(
      children: [
        TitleSwitchButton(title: '하루종일', value: _isAllDay, onChanged: null),
        TitleTextLabel(
          title: _isAllDay ? '입실 일' : '입실 일시',
          content: _startTime.formattedDateTime(dateOnly: _isAllDay),
          scaleDownToFit: true,
        ),
        TitleTextLabel(
          title: _isAllDay ? '퇴실 일' : '퇴실 일시',
          content: displayEnd.formattedDateTime(dateOnly: _isAllDay),
          scaleDownToFit: true,
        ),
      ],
    );
  }

  Widget _buildSection3Edit() {
    // 종일 이벤트 picker 표시용: endTime은 다음날 자정(exclusive)이므로 -1일 보정
    final displayEndTime = _isAllDay
        ? _endTime.subtract(const Duration(days: 1))
        : _endTime;

    return GroupedFormContainer(
      children: [
        TitleSwitchButton(
          title: '하루종일',
          value: _isAllDay,
          onChanged: _onAllDayChanged,
        ),
        TitleDateTimeButton(
          title: _isAllDay ? '입실 일' : '입실 일시',
          content: _startTime.formattedDateTime(dateOnly: _isAllDay),
          isOpen: _isStartPickerOpen,
          onPressed: () => setState(() {
            _isStartPickerOpen = !_isStartPickerOpen;
            if (_isStartPickerOpen) _isEndPickerOpen = false;
          }),
          mode: _isAllDay
              ? CupertinoDatePickerMode.date
              : CupertinoDatePickerMode.dateAndTime,
          initialDateTime: _startTime,
          minimumDateTime: earliestReservationStart,
          maximumDateTime: _isAllDay ? calendarLastDay : latestReservationStart,
          onDateTimeChanged: (dt) {
            setState(() {
              _startTime = dt;
              // 입실이 퇴실과 같거나 이후면 퇴실을 1시간/1일 뒤로 조정
              if (!_endTime.isAfter(dt)) {
                _endTime = pushedReservationEnd(dt, isAllDay: _isAllDay);
              }
            });
            _recalculatePrice();
          },
        ),
        TitleDateTimeButton(
          title: _isAllDay ? '퇴실 일' : '퇴실 일시',
          content: displayEndTime.formattedDateTime(dateOnly: _isAllDay),
          isOpen: _isEndPickerOpen,
          onPressed: () => setState(() {
            _isEndPickerOpen = !_isEndPickerOpen;
            if (_isEndPickerOpen) _isStartPickerOpen = false;
          }),
          mode: _isAllDay
              ? CupertinoDatePickerMode.date
              : CupertinoDatePickerMode.dateAndTime,
          initialDateTime: displayEndTime,
          minimumDateTime: _isAllDay ? calendarStart : earliestReservationEnd,
          maximumDateTime: _isAllDay ? calendarLastDay : latestReservationEnd,
          // 종일 이벤트: 사용자가 선택한 날짜에 +1일하여 iCal 관례(exclusive) 유지
          onDateTimeChanged: (dt) {
            final newEnd = _isAllDay ? dt.add(const Duration(days: 1)) : dt;
            setState(() {
              _endTime = newEnd;
              // 퇴실이 입실과 같거나 이전이면 입실을 퇴실 1시간/1일 앞으로 밀어냄
              if (!newEnd.isAfter(_startTime)) {
                _startTime = pushedReservationStart(
                  newEnd,
                  isAllDay: _isAllDay,
                );
              }
            });
            _recalculatePrice();
          },
        ),
      ],
    );
  }

  // ── 섹션 4: 결제 정보 ────────────────────────────────────────────────────

  /// 편집 화면 결제 정보 footer의 공휴일 안내. 표시할 것이 없으면 null.
  Widget? get _holidayPriceNoteText {
    final note = holidayPriceNote(
      priceSetting: _effectivePriceSetting,
      start: _startTime,
      end: _endTime,
      isAllDay: _isAllDay,
      isHoliday: _holidayChecker,
      holidays: ref.watch(holidayCalendarControllerProvider),
      snapshotKeys: _holidaySnapshotKeys,
    );
    return note == null ? null : HolidayPriceNoteText(note);
  }

  /// 읽기 전용 화면 결제 정보 footer의 공휴일 안내 — 저장된 요금에 대한 것만 알린다
  Widget? get _savedHolidayPriceNoteText {
    final holidays = ref.watch(holidayCalendarControllerProvider);
    final note = holidayPriceNote(
      priceSetting: _saved.priceSetting,
      start: _saved.startTime,
      end: _saved.endTime,
      isAllDay: _saved.isAllDay,
      isHoliday: _saved.holidayCheckerFor(_saved, holidays.calendar),
      holidays: holidays,
      snapshotKeys: _saved.holidaySnapshotKeysFor(_saved),
    );
    return note == null ? null : HolidayPriceNoteText(note);
  }

  Widget _buildSection4ReadOnly() {
    final holidayNoteText = _savedHolidayPriceNoteText;
    return GroupedFormContainer(
      footer: holidayNoteText == null
          ? null
          : Padding(
              padding: const EdgeInsetsDirectional.only(
                start: horizontalPadding,
                top: 8,
              ),
              child: holidayNoteText,
            ),
      children: [
        TitleTextLabel(title: '예약 플랫폼', content: _platform.displayName),
        TitleTextLabel(title: '결제 방식', content: _paymentMethod.displayName),
        TitleNavigationButton(
          title: '요금',
          content: _saved.calculatedPrice.formattedPrice,
          useTabularFigures: true,
          onPressed: _onSavedPricePressed,
        ),
        TitleTextLabel(
          title: '추가 요금/할인',
          content: _saved.priceAdjustment.formattedPrice,
          scaleDownToFit: true,
        ),
        TitleTextLabel(
          title: '최종 요금',
          content: _saved.totalPrice.formattedPrice,
          scaleDownToFit: true,
        ),
      ],
    );
  }

  Widget _buildSection4Edit(TextTheme textTheme) {
    final adjustment =
        int.tryParse(
          _adjustmentController.text.replaceAll(',', '').replaceAll('원', ''),
        ) ??
        0;
    final footerStyle = textTheme.labelMedium?.copyWith(
      color: context.secondaryLabel,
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
            if (!_usesSavedPriceSetting && _currentPriceSetting != null)
              Text('요금은 점포의 현재 요금 기준으로 계산됩니다', style: footerStyle),
            ?_holidayPriceNoteText,
            Text('할인인 경우 -[값]을 입력해주세요 (예: -2,000)', style: footerStyle),
          ],
        ),
      ),
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: horizontalPadding,
          ),
          child: TitlePopupButton<ReservationPlatform>(
            title: '예약 플랫폼',
            selectedValue: _platform,
            items: ReservationPlatform.values,
            itemLabelBuilder: (p) => p.displayName,
            onSelected: (p) => setState(() => _platform = p),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: horizontalPadding,
          ),
          child: TitlePopupButton<PaymentMethod>(
            title: '결제 방식',
            selectedValue: _paymentMethod,
            items: PaymentMethod.values,
            itemLabelBuilder: (m) => m.displayName,
            onSelected: (m) => setState(() => _paymentMethod = m),
          ),
        ),
        TitleNavigationButton(
          title: '요금',
          content: _calculatedPrice.formattedPrice,
          useTabularFigures: true,
          onPressed: _onPricePressed,
        ),
        TitleTextField(
          title: '추가 요금/할인',
          controller: _adjustmentController,
          useTabularFigures: true,
          focusNode: _adjustmentFocusNode,
          onChanged: (_) => setState(() {}),
          keyboardType: const TextInputType.numberWithOptions(signed: true),
          inputFormatters: [const PriceInputFormatter(allowNegative: true)],
        ),
        TitleTextLabel(
          title: '최종 요금',
          content: (_calculatedPrice + adjustment).formattedPrice,
          scaleDownToFit: true,
        ),
      ],
    );
  }

  // ── 섹션 5: 안내문 (읽기 전용 전용) ──────────────────────────────────────

  Widget _buildSection5(TextTheme textTheme) {
    return GroupedFormContainer(
      header: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: horizontalPadding,
          bottom: 8,
        ),
        child: Text(
          '$_reservationCount번째 예약입니다.',
          style: textTheme.bodyMedium?.copyWith(color: context.secondaryLabel),
        ),
      ),
      children: [
        TextActionButton(
          title: '입금 안내문',
          onPressed: () => context.push(
            '${SCRoute.home.fullPath}/${SCRoute.paymentInstruction.path}',
            extra: _saved,
          ),
        ),
        TextActionButton(
          title: '확정 안내문',
          onPressed: () => context.push(
            '${SCRoute.home.fullPath}/${SCRoute.confirmationNotice.path}',
            extra: _saved,
          ),
        ),
      ],
    );
  }
}

// ── Private 위젯 ───────────────────────────────────────────────────────────

/// 메모 읽기 전용 표시 위젯.
///
/// 메모 내용을 멀티라인으로 표시. 비어있으면 placeholder 스타일.
class _ReadOnlyMemo extends StatelessWidget {
  const _ReadOnlyMemo({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final isEmpty = text.isEmpty;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: memoMinHeight),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          horizontalPadding,
          12,
          horizontalPadding,
          32,
        ),
        child: Align(
          alignment: AlignmentDirectional.topStart,
          child: Text(
            isEmpty ? '메모' : text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.normal,
              color: isEmpty ? context.tertiaryLabel : context.label,
            ),
          ),
        ),
      ),
    );
  }
}

// ── show 함수 ──────────────────────────────────────────────────────────────

const double _kModalInitialSize = 0.62;
const double _kModalMaxSize = 1.0;

/// 예약 확인 모달 표시.
///
/// 읽기 전용으로 시작하며, 편집 버튼으로 인라인 편집 모드 전환 가능.
/// [onSaved]는 편집 완료 탭 시 수정된 [Reservation]을 전달받는 콜백.
///
/// 두 개의 snap 위치:
/// - 소(초기): 예약자 정보와 메모 앞부분까지 보이는 높이
/// - 대: 전체 높이 (편집 모드 진입 시 자동 확장)
Future<void> showReservationDetailModal(
  BuildContext context,
  Reservation reservation, {
  List<StoreSummary>? availableStores,
  List<SpaceOption>? initialSpaceOptions,
  required ReservationSavedCallback onSaved,
  required Future<bool> Function(Reservation) onDeleted,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    barrierColor: modalBarrierColor,
    builder: (ctx) => LayoutBuilder(
      builder: (_, constraints) => ReservationDetailModal(
        reservation: reservation,
        availableStores: availableStores,
        initialSpaceOptions: initialSpaceOptions,
        onSaved: onSaved,
        onDeleted: onDeleted,
        maxAvailableHeight: constraints.maxHeight,
      ),
    ),
  );
}
