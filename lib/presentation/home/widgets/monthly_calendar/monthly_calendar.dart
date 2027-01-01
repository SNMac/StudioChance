import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/home/utils/calendar_events_utils.dart';
import 'package:studio_chance/presentation/home/widgets/monthly_calendar/monthly_calendar_grid.dart';
import 'package:studio_chance/presentation/home/widgets/monthly_calendar/monthly_calendar_header.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/home_calendar_controller.dart';
import 'package:studio_chance/presentation/providers/home_reservations_provider.dart';
import 'package:studio_chance/presentation/providers/home_store_filter_controller.dart';

/// 월간 캘린더 (요일 헤더 + 날짜 그리드 조합, PageView로 좌우 스크롤 가능)
class MonthlyCalendar extends ConsumerStatefulWidget {
  const MonthlyCalendar({super.key});

  @override
  ConsumerState<MonthlyCalendar> createState() => _MonthlyCalendarState();
}

class _MonthlyCalendarState extends ConsumerState<MonthlyCalendar> {
  static const _pageCount = (calendarMaxYear - calendarMinYear + 1) * 12;

  late final PageController _pageController;

  /// animateToPage 진행 중 플래그
  /// onPageChanged가 중간 페이지마다 displayedMonth를 업데이트하는 것을 방지
  bool _isAnimating = false;

  /// 날짜마다 그릴 예약 점. 접으면 예약을 더 보지 않지만, 접히는 애니메이션 동안 점이 먼저
  /// 사라지지 않도록 마지막 값을 남겨 둔다
  Map<DateTime, List<StoreColor>> _reservationDots = const {};

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: _pageForMonth(
        ref.read(homeCalendarControllerProvider).displayedMonth,
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// displayedMonth에 해당하는 PageView 페이지로 이동 (애니메이션 또는 즉시)
  void _syncPageToMonth(DateTime month) {
    final targetPage = _pageForMonth(month);
    if (!_pageController.hasClients ||
        _pageController.page?.round() == targetPage) {
      return;
    }
    final kind = ref
        .read(homeCalendarControllerProvider.notifier)
        .consumeMonthlyTransition();
    if (kind == CalendarTransitionKind.animate) {
      _isAnimating = true;
      _pageController
          .animateToPage(
            targetPage,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          )
          .then((_) {
            if (mounted) _isAnimating = false;
          });
    } else {
      _pageController.jumpToPage(targetPage);
    }
  }

  /// 월을 페이지 인덱스로 변환. 첫 페이지는 캘린더 범위의 첫 달이다
  int _pageForMonth(DateTime month) =>
      (month.year - calendarMinYear) * 12 + month.month - 1;

  /// 페이지 인덱스를 해당 월의 DateTime으로 변환
  DateTime _monthForPage(int page) => DateTime(calendarMinYear, page + 1);

  /// 보고 있는 달의 앞뒤 두 달까지 불러와 점을 구한다. 앞뒤 한 달만 불러오면 화면이 절반쯤
  /// 넘어간 뒤에야 다음에 볼 달을 불러와, 빠르게 넘길 때 점이 늦게 뜬다
  Map<DateTime, List<StoreColor>> _watchReservationDots() {
    final month = ref.watch(
      homeCalendarControllerProvider.select((s) => s.displayedMonth),
    );
    final reservations = visibleReservationsOf([
      for (var offset = -2; offset <= 2; offset++)
        ref.watch(
          homeReservationsProvider(DateTime(month.year, month.month + offset))
              .select((loaded) => loaded.value?.reservations),
        ),
    ], selectedStoreIds: ref.watch(homeStoreFilterControllerProvider));
    final storeInfos = ref.watch(
      currentUserProvider.select((user) => user.value?.memberStoreInfos),
    );
    return reservationDotsByDate(
      reservations,
      storeInfos: storeInfos ?? const [],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isVisible = ref.watch(
      homeCalendarControllerProvider.select((s) => s.isMonthlyCalendarVisible),
    );
    if (isVisible) _reservationDots = _watchReservationDots();

    // 외부(selectDate, goToToday 등)에서 displayedMonth가 변경될 때 PageView 동기화
    ref.listen(homeCalendarControllerProvider.select((s) => s.displayedMonth), (
      prev,
      next,
    ) {
      if (prev == next) return;
      _syncPageToMonth(next);
    });

    // 월간 캘린더가 열릴 때 현재 displayedMonth로 페이지 동기화
    // (숨겨진 상태에서 jumpToPage가 실패할 경우를 대비)
    ref.listen(
      homeCalendarControllerProvider.select((s) => s.isMonthlyCalendarVisible),
      (prev, next) {
        if (next == true) {
          final displayedMonth = ref.read(
            homeCalendarControllerProvider.select((s) => s.displayedMonth),
          );
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _syncPageToMonth(displayedMonth);
          });
        }
      },
    );

    return ColoredBox(
      color: context.systemBackground,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            // 요일 헤더
            SizedBox(
              height: monthlyCalendarWeekdayRowHeight,
              child: const MonthlyCalendarHeader(),
            ),
            // 날짜 그리드: 남은 공간 모두 사용
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pageCount,
                onPageChanged: (index) {
                  // 애니메이션 중에는 중간 페이지의 displayedMonth 업데이트 건너뜀
                  // → 네비바 연/월이 중간 달을 순차 표시하는 현상 방지
                  if (_isAnimating) return;
                  final newMonth = _monthForPage(index);
                  ref
                      .read(homeCalendarControllerProvider.notifier)
                      .setDisplayedMonth(newMonth);
                },
                itemBuilder: (context, index) {
                  return MonthlyCalendarGrid(
                    displayedMonth: _monthForPage(index),
                    reservationDots: _reservationDots,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
