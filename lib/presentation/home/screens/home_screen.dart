import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/store_member_info.dart';
import 'package:studio_chance/domain/entities/store_summary.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';
import 'package:studio_chance/common/enums/payment_method.dart';
import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/exceptions/app_exception.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/context_route.dart';
import 'package:studio_chance/presentation/commons/widgets/app_toast.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/loading_overlay.dart';
import 'package:studio_chance/presentation/commons/widgets/tab_stack.dart';
import 'package:studio_chance/presentation/home/widgets/home_nav_bar.dart';
import 'package:studio_chance/presentation/home/widgets/home_tab_bar.dart';
import 'package:studio_chance/presentation/home/widgets/monthly_calendar/monthly_calendar.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_create_modal.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_detail_modal.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/three_day_calendar.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/holiday_calendar_controller.dart';
import 'package:studio_chance/presentation/providers/home_calendar_controller.dart';
import 'package:studio_chance/presentation/providers/home_reservation_actions_controller.dart';
import 'package:studio_chance/presentation/providers/home_reservations_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with TabLeaveMixin {
  bool _isLoadingForModal = false;
  bool _showLoadingOverlay = false;
  Timer? _overlayTimer;

  /// 예약을 불러오지 못했다고 이미 알린 점포 (달마다). 5초마다 다시 연결하거나 달을 오갈 때 같은
  /// 안내를 되풀이하지 않는다
  final Map<DateTime, Set<String>> _notifiedFailures = {};
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(onShow: _onAppShown);
    // 예약 모달이 열리자마자 공휴일 요금을 계산할 수 있도록 올해·내년분을 미리 불러온다
    final thisYear = DateTime.now().year;
    ref.read(holidayCalendarControllerProvider.notifier).ensureYears({
      thisYear,
      thisYear + 1,
      ..._yearsShownWith(
        ref.read(homeCalendarControllerProvider).displayedMonth,
      ),
    });
  }

  /// [month]를 볼 때 캘린더에 보이는 연도. 1월과 12월에는 앞뒤 해의 날짜도 보인다
  Set<int> _yearsShownWith(DateTime month) => {
    for (final offset in [-1, 0, 1])
      DateTime(month.year, month.month + offset).year,
  };

  /// 예약 구독을 끊고 다시 들어올 때 새로 구독한다. 불러오지 못한 점포는 다시 연결하지 않고
  /// 비워 두므로, 그대로 두면 앱을 끌 때까지 그 점포의 예약이 없는 것처럼 보인다
  @override
  void onTabLeft() {
    _notifiedFailures.clear();
    ref.invalidate(homeReservationsProvider);
    unawaited(
      context.untilTabVisible().then((_) {
        if (mounted) _retryFailedHolidays();
      }),
    );
  }

  void _retryFailedHolidays() =>
      ref.read(holidayCalendarControllerProvider.notifier).retryFailedYears();

  /// 앱을 끄지 않고 며칠씩 홈만 볼 수 있으므로, 앱을 다시 열 때마다 아직 불러오지 못한 점포를 알린다
  void _onAppShown() {
    _notifiedFailures.clear();
    // 숨은 홈에서 읽으면 멈춰 둔 예약 구독을 다시 시작한다
    if (!context.isInVisibleTab) return;
    _retryFailedHolidays();
    _notifyFailures(ref.read(visibleReservationFailuresProvider));
  }

  /// 달력에는 예약이 없는 것처럼 보이므로 불러오지 못한 점포를 알린다. 다시 불러왔다가 또 실패하면
  /// 새로 알린다
  void _notifyFailures(Map<DateTime, Set<String>> failures) {
    final newStoreIds = <String>{};
    failures.forEach((month, storeIds) {
      newStoreIds.addAll(
        storeIds.difference(_notifiedFailures[month] ?? const {}),
      );
      _notifiedFailures[month] = storeIds;
    });

    final storeInfos =
        ref.read(currentUserProvider).value?.memberStoreInfos ?? const [];
    final names = [
      for (final info in storeInfos)
        if (newStoreIds.contains(info.id)) info.name,
    ];
    if (names.isEmpty) return;
    final others = names.length > 1 ? ' 외 ${names.length - 1}곳' : '';
    showAppToast(context, '${names.first}$others의 예약을 불러오지 못했습니다');
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _overlayTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMonthlyCalendarVisible = ref.watch(
      homeCalendarControllerProvider.select((s) => s.isMonthlyCalendarVisible),
    );
    final displayedMonth = ref.watch(
      homeCalendarControllerProvider.select((s) => s.displayedMonth),
    );
    final calendarHeight = monthlyCalendarHeightForMonth(displayedMonth);
    final storeInfos = ref.watch(
      currentUserProvider.select((u) => u.value?.memberStoreInfos ?? []),
    );
    final selectedStartDate = ref.watch(
      homeCalendarControllerProvider.select((s) => s.selectedStartDate),
    );

    ref.listen(
      homeCalendarControllerProvider.select((s) => s.displayedMonth),
      (_, month) => ref
          .read(holidayCalendarControllerProvider.notifier)
          .ensureYears(_yearsShownWith(month)),
    );

    ref.listen(homeReservationActionsControllerProvider, (_, next) {
      next.whenOrNull(
        error: (e, _) {
          if (!context.mounted) return;
          if (e is AppException && !e.isSilentable) {
            showCustomAlertDialog(
              context: context,
              title: e.title,
              content: e.content,
              showCancel: false,
            );
          } else if (e is! AppException) {
            showCustomAlertDialog(
              context: context,
              title: '오류',
              content: '잠시 후 다시 시도해 주세요.',
              showCancel: false,
            );
          }
        },
      );
    });

    // 다른 탭을 보는 동안에는 듣지 않는다. 들으면 다른 탭 위에 안내를 띄운다
    if (TabScope.isActiveOf(context)) {
      ref.listen(
        visibleReservationFailuresProvider,
        (_, next) => _notifyFailures(next),
      );
    }

    // 관리자·스태프인 점포에만 예약을 만들 수 있다. 삭제 예정 점포는 뺀다
    final canCreateReservation = storeInfos.any(
      (info) => info.canWriteReservations,
    );

    return Stack(
      children: [
        Scaffold(
          backgroundColor: context.systemBackground,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                const HomeNavBar(),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  height: isMonthlyCalendarVisible ? calendarHeight : 0,
                  clipBehavior: Clip.hardEdge,
                  decoration: const BoxDecoration(),
                  child: OverflowBox(
                    maxHeight: calendarHeight,
                    alignment: Alignment.topCenter,
                    // 글자 배율 1.0 고정 (#58): 캘린더 높이(monthlyCalendarHeightForMonth)와
                    // 요일 헤더·날짜 셀·오늘 날짜 원(24×24)이 상수라 글자가 커지면
                    // 잘리거나 줄바꿈된다
                    child: MediaQuery.withNoTextScaling(
                      child: const MonthlyCalendar(),
                    ),
                  ),
                ),
                Expanded(
                  // 글자 배율 1.0 고정 (#58): 헤더·시간 레이블·현재 시간 캡슐·예약 셀이
                  // 상수 또는 시간 비례 높이라 글자가 커지면 넘치거나 잘린다. 예약 셀은
                  // 1.15배에서도 종일 슬롯을 넘는다. 예약 내용은 예약 상세·목록 모달에서
                  // 기기 배율로 볼 수 있다 (모달은 Navigator 위라 이 고정을 받지 않는다)
                  child: MediaQuery.withNoTextScaling(
                    child: ThreeDayCalendar(
                      onOpenDetailModal: _onOpenDetailModal,
                      isInteractionBlocked: _isLoadingForModal,
                    ),
                  ),
                ),
              ],
            ),
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          floatingActionButton: canCreateReservation
              ? _AddReservationFab(
                  enabled: !_isLoadingForModal,
                  onPressed: () =>
                      _onAddReservation(storeInfos, selectedStartDate),
                )
              : null,
          bottomNavigationBar: const HomeTabBar(),
        ),
        LoadingOverlay(isLoading: _showLoadingOverlay),
      ],
    );
  }

  Future<void> _onOpenDetailModal(
    Reservation reservation,
    List<StoreSummary>? availableStores,
  ) async {
    if (_isLoadingForModal) return;

    setState(() => _isLoadingForModal = true);
    _overlayTimer = Timer(const Duration(seconds: 1), () {
      if (mounted) setState(() => _showLoadingOverlay = true);
    });

    List<SpaceOption>? spaceOptions;
    try {
      spaceOptions = await ref
          .read(homeReservationActionsControllerProvider.notifier)
          .getStoreSpaceOptions(reservation.storeSummary.id);
    } finally {
      _overlayTimer?.cancel();
      _overlayTimer = null;
      if (mounted) {
        setState(() {
          _isLoadingForModal = false;
          _showLoadingOverlay = false;
        });
      }
    }

    if (!mounted || !context.isInVisibleTab) return;
    await showReservationDetailModal(
      context,
      reservation,
      availableStores: availableStores,
      initialSpaceOptions: spaceOptions,
      onSaved:
          (
            updated, {
            required original,
            required applyCurrentPrice,
            required allowOverlap,
          }) {
            return ref
                .read(homeReservationActionsControllerProvider.notifier)
                .updateReservation(
                  updated,
                  original: original,
                  applyCurrentPrice: applyCurrentPrice,
                  allowOverlap: allowOverlap,
                );
          },
      onDeleted: (current) {
        return ref
            .read(homeReservationActionsControllerProvider.notifier)
            .deleteReservation(current);
      },
    );
  }

  Future<void> _onAddReservation(
    List<UserStoreInfo> storeInfos,
    DateTime selectedStartDate,
  ) async {
    final currentUser = ref.read(currentUserProvider).value;
    if (currentUser == null) return;

    if (_isLoadingForModal) return;

    final creatableInfos = storeInfos
        .where((info) => info.canWriteReservations)
        .toList();
    final defaultInfo = creatableInfos.first;
    final defaultStoreSummary = defaultInfo.toStoreSummary();
    final availableStores = creatableInfos
        .map((info) => info.toStoreSummary())
        .toList();

    final start = DateTime(
      selectedStartDate.year,
      selectedStartDate.month,
      selectedStartDate.day,
      10,
      0,
    );
    final initialReservation = Reservation(
      // 저장할 때마다 만들면, 저장됐는데 응답만 받지 못해 다시 저장할 때 예약이 하나 더 생긴다
      id: const Uuid().v4(),
      storeSummary: defaultStoreSummary,
      writer: StoreMemberInfo(user: currentUser, role: defaultInfo.role),
      status: ReservationStatus.pending,
      customerName: '',
      headCount: 0,
      customerPhone: '',
      memo: '',
      isAllDay: false,
      startTime: start,
      endTime: start.add(const Duration(hours: 1)),
      platform: ReservationPlatform.naver,
      paymentMethod: PaymentMethod.bankTransfer,
      calculatedPrice: 0,
      priceAdjustment: 0,
      totalPrice: 0,
    );

    // 공간 옵션 선 조회 — fetch 중에만 버튼 비활성화, 1초 이상 지연 시 LoadingOverlay 표시
    setState(() => _isLoadingForModal = true);
    _overlayTimer = Timer(const Duration(seconds: 1), () {
      if (mounted) setState(() => _showLoadingOverlay = true);
    });

    List<SpaceOption>? initialSpaceOptions;
    try {
      initialSpaceOptions = await ref
          .read(homeReservationActionsControllerProvider.notifier)
          .getStoreSpaceOptions(defaultInfo.id);
    } finally {
      // fetch 완료(성공·오류) 즉시 타이머 취소 및 로딩 상태 해제
      _overlayTimer?.cancel();
      _overlayTimer = null;
      if (mounted) {
        setState(() {
          _isLoadingForModal = false;
          _showLoadingOverlay = false;
        });
      }
    }

    if (!mounted || !context.isInVisibleTab) return;
    await showReservationCreateModal(
      context,
      initialReservation,
      availableStores: availableStores,
      initialSpaceOptions: initialSpaceOptions,
      onSaved: (reservation, {required allowOverlap}) {
        return ref
            .read(homeReservationActionsControllerProvider.notifier)
            .createReservation(reservation, allowOverlap: allowOverlap);
      },
    );
  }
}

// ── FAB 위젯 ──────────────────────────────────────────────────────────────────

/// 예약 등록 버튼 (44×44 원형, 강조색 배경, plus 아이콘)
class _AddReservationFab extends StatelessWidget {
  const _AddReservationFab({required this.onPressed, required this.enabled});

  final VoidCallback onPressed;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: enabled ? onPressed : null,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: colorScheme.primary,
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Icon(
          CupertinoIcons.plus,
          size: 20,
          color: colorScheme.onPrimary,
        ),
      ),
    );
  }
}
