import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/store_summary.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/text_style_extension.dart';
import 'package:studio_chance/presentation/commons/widgets/tab_stack.dart';
import 'package:studio_chance/presentation/home/utils/calendar_day_kind.dart';
import 'package:studio_chance/presentation/home/utils/calendar_events_utils.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/all_day_row.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/current_time_indicator.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/time_grid.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/holiday_calendar_controller.dart';
import 'package:studio_chance/presentation/providers/home_calendar_controller.dart';
import 'package:studio_chance/presentation/providers/home_reservations_provider.dart';
import 'package:studio_chance/presentation/providers/home_store_filter_controller.dart';
import 'package:studio_chance/presentation/providers/hour_height_preference_provider.dart';

/// 3일 캘린더 최상위 위젯
/// - 좌측 고정 시간 열 (시간 레이블 + 현재 시간 캡슐)
/// - 우측 PageView (viewportFraction: 1/3, 1페이지=1일, 3일 동시 표시)
/// - 수직 스크롤: 페이지별 ScrollController + 중앙 offset 동기화
class ThreeDayCalendar extends ConsumerStatefulWidget {
  const ThreeDayCalendar({
    super.key,
    required this.onOpenDetailModal,
    required this.isInteractionBlocked,
  });

  /// 예약 셀 탭 시 상세 모달을 여는 콜백.
  /// availableStores는 ThreeDayCalendar 내부에서 커리되어 주입된다.
  final Future<void> Function(Reservation, List<StoreSummary>?)
  onOpenDetailModal;

  /// true이면 셀 터치를 완전히 차단한다 (로딩 중 중복 탭 방지).
  final bool isInteractionBlocked;

  @override
  ConsumerState<ThreeDayCalendar> createState() => _ThreeDayCalendarState();
}

class _ThreeDayCalendarState extends ConsumerState<ThreeDayCalendar> {
  // 첫 페이지의 날짜는 calendarStart다
  static final _pageCount = calendarEnd.difference(calendarStart).inDays;

  // 오늘의 페이지 인덱스. 앱을 켠 채 자정을 넘길 수 있어 화면을 새로 만들 때마다 구한다
  final int _initialPage = _todayPageIndex();

  static int _todayPageIndex() {
    final now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(calendarStart).inDays;
  }

  late final PageController _pageController;
  late final ScrollController _timeColumnScrollController;

  /// 현재 수직 스크롤 오프셋 (모든 날짜 열과 시간 열이 공유)
  double _currentVerticalOffset = 0.0;

  /// 처음 현재 시간으로 스크롤한 오프셋. [_currentVerticalOffset]과 다르면 그 뒤 스크롤한 것이다
  double? _initialVerticalOffset;

  /// 재진입 방지 플래그 (_syncAllScrollControllers 무한 루프 방지)
  bool _isSyncing = false;

  /// animateToPage 진행 중 플래그
  /// onPageChanged가 중간 페이지마다 selectDateFromSwipe를 호출하는 것을 방지
  bool _isPageAnimating = false;

  /// animateToPage 중에 scrollToCurrentTime 요청이 들어온 경우 완료 후 실행
  bool _scrollToCurrentTimePending = false;

  /// 페이지 인덱스 → ScrollController 맵 (수직 스크롤 동기화)
  final Map<int, ScrollController> _dayScrollControllers = {};

  /// 핀치 줌 시작 시점의 hourHeight 기준값
  double _baseHourHeight = defaultHourHeight;

  /// 종일 행 펼침 여부. 3일 열이 상태를 공유한다 (토글 버튼이 시간 열에 하나).
  bool _isAllDayExpanded = true;

  /// 화면 왼쪽 첫 번째 열의 페이지 인덱스. 종일 행 높이 계산 기준.
  late int _visiblePage = _initialPage;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: _initialPage,
      viewportFraction: 1 / 3,
    );
    _timeColumnScrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrentTime();
      _initialVerticalOffset = _currentVerticalOffset;
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _timeColumnScrollController.dispose();
    for (final ctrl in _dayScrollControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  /// 페이지별 ScrollController 반환 (없으면 생성 또는 재생성, 리스너 자동 등록)
  ///
  /// 핵심 문제: ScrollController.initialScrollOffset은 final이라 최초 생성 시점에 고정됨.
  /// Flutter는 컨트롤러가 새 ScrollPosition에 재연결(re-attach)될 때마다 이 값을 사용함.
  ///
  /// 버그 경로:
  ///   1. 페이지가 cache extent 밖으로 나가면 위젯 unmount → hasClients = false
  ///   2. 이 사이 _currentVerticalOffset이 변경됨
  ///   3. 페이지 재진입 → itemBuilder 호출 → putIfAbsent가 기존 ctrl 반환
  ///   4. 재연결 시 stale initialScrollOffset으로 position 초기화 → notifyListeners
  ///   5. isInitialized = true 상태이므로 listener가 stale offset을 _currentVerticalOffset에 씀
  ///   6. 전체 열이 잘못된 위치로 snap됨
  ///
  /// 해결: hasClients = false인 기존 컨트롤러를 감지 → dispose 후 현재 offset으로 재생성
  ScrollController _controllerForPage(int page) {
    // 페이지가 unmount되었다가 remount될 때: 기존 컨트롤러의 initialScrollOffset이 stale함
    // → dispose하고 현재 _currentVerticalOffset으로 재생성
    final existing = _dayScrollControllers[page];
    if (existing != null && !existing.hasClients) {
      existing.dispose();
      _dayScrollControllers.remove(page);
    }

    return _dayScrollControllers.putIfAbsent(page, () {
      final ctrl = ScrollController(
        initialScrollOffset: _currentVerticalOffset,
      );
      // isInitialized = false 동안 listener 무시 → 초기 attach 시 발생하는
      // notifyListeners가 _currentVerticalOffset을 덮어쓰는 것 방지.
      // scheduleInit()에서 hasClients 확인 + offset 교정 완료 후 isInitialized = true.
      var isInitialized = false;
      ctrl.addListener(() {
        if (_isSyncing || !ctrl.hasClients) return;
        if (!isInitialized) return;
        final offset = ctrl.offset;
        if (ctrl.position.hasContentDimensions) {
          final maxExtent = ctrl.position.maxScrollExtent;
          if (offset < 0 || offset > maxExtent) {
            // bouncing 중: correctPixels로 다른 컨트롤러에 overscroll 전파
            // jumpTo()는 범위 밖 값을 거부하므로 correctPixels 사용
            _syncAllScrollControllersBouncing(offset, except: ctrl);
            return; // _currentVerticalOffset은 정상 범위 값만 추적
          }
        }
        if (offset == _currentVerticalOffset) return;
        _currentVerticalOffset = offset;
        _syncAllScrollControllers(offset, except: ctrl);
      });

      // hasClients = true 확인 후 offset 교정 → isInitialized = true
      // hasClients = false이면 다음 프레임에서 재시도 (evict 시 containsValue로 자동 중단)
      void scheduleInit() {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_dayScrollControllers.containsValue(ctrl)) return;
          if (!ctrl.hasClients) {
            scheduleInit();
            return;
          }
          if (ctrl.offset != _currentVerticalOffset) {
            _isSyncing = true;
            try {
              ctrl.jumpTo(_currentVerticalOffset);
            } catch (_) {}
            _isSyncing = false;
          }
          isInitialized = true;
        });
      }

      scheduleInit();
      return ctrl;
    });
  }

  /// 모든 날짜 열 + 시간 열 수직 스크롤 동기화 (재진입 방지)
  void _syncAllScrollControllers(double offset, {ScrollController? except}) {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      for (final ctrl in _dayScrollControllers.values) {
        if (ctrl == except) continue;
        if (!ctrl.hasClients || ctrl.offset == offset) continue;
        try {
          ctrl.jumpTo(offset);
        } catch (_) {} // 스크롤 위치가 아직 attach 안 된 경우 무시
      }
      if (_timeColumnScrollController.hasClients &&
          _timeColumnScrollController.offset != offset) {
        try {
          _timeColumnScrollController.jumpTo(offset);
        } catch (_) {} // 동일
      }
    } finally {
      _isSyncing = false;
    }
  }

  /// bouncing 중 overscroll offset을 모든 컨트롤러에 전파
  /// correctPixels는 bounds 체크 없이 직접 pixels 설정 → 음수/초과 offset 전달 가능
  void _syncAllScrollControllersBouncing(
    double offset, {
    ScrollController? except,
  }) {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      for (final ctrl in _dayScrollControllers.values) {
        if (ctrl == except || !ctrl.hasClients) continue;
        try {
          ctrl.position.correctPixels(offset);
          ctrl.position.notifyListeners();
        } catch (_) {} // position이 아직 attach 안 된 경우 무시
      }
      if (_timeColumnScrollController.hasClients) {
        try {
          _timeColumnScrollController.position.correctPixels(offset);
          _timeColumnScrollController.position.notifyListeners();
        } catch (_) {} // 동일
      }
    } finally {
      _isSyncing = false;
    }
  }

  /// 현재 페이지 ±5 범위 밖의 ScrollController를 해제하여 메모리 누수 방지
  void _evictDistantControllers(int currentPage) {
    final toRemove = _dayScrollControllers.keys
        .where((page) => (page - currentPage).abs() > 5)
        .toList();
    for (final page in toRemove) {
      _dayScrollControllers.remove(page)?.dispose();
    }
  }

  /// 현재 시간이 뷰포트 중앙에 오도록 스크롤
  void _scrollToCurrentTime() {
    final hourHeight = ref.read(homeCalendarControllerProvider).hourHeight;
    final now = DateTime.now();
    final currentOffset = hourHeight * (now.hour + now.minute / 60);

    // 임의의 active controller로 viewportDimension 파악
    double viewportHeight = 600; // fallback
    for (final ctrl in _dayScrollControllers.values) {
      if (ctrl.hasClients) {
        viewportHeight = ctrl.position.viewportDimension;
        break;
      }
    }
    if (_timeColumnScrollController.hasClients) {
      viewportHeight = _timeColumnScrollController.position.viewportDimension;
    }

    final maxExtent = (hourHeight * 24 - viewportHeight).clamp(
      0.0,
      double.infinity,
    );
    final target = (currentOffset - viewportHeight / 2).clamp(0.0, maxExtent);
    _currentVerticalOffset = target;
    _syncAllScrollControllers(target);
  }

  /// 지정 시간이 뷰포트 중앙에 오도록 스크롤 (isContinuation 탭 후 호출)
  void _scrollToTime(DateTime time) {
    final hourHeight = ref.read(homeCalendarControllerProvider).hourHeight;
    final offset = hourHeight * (time.hour + time.minute / 60);

    double viewportHeight = 600; // fallback
    for (final ctrl in _dayScrollControllers.values) {
      if (ctrl.hasClients) {
        viewportHeight = ctrl.position.viewportDimension;
        break;
      }
    }
    if (_timeColumnScrollController.hasClients) {
      viewportHeight = _timeColumnScrollController.position.viewportDimension;
    }

    final maxExtent = (hourHeight * 24 - viewportHeight).clamp(
      0.0,
      double.infinity,
    );
    final target = (offset - viewportHeight / 2).clamp(0.0, maxExtent);
    _currentVerticalOffset = target;
    _syncAllScrollControllers(target);
  }

  /// [scrollToTimeTriggerProvider]에 남은 시간으로 스크롤하고 값을 비운다.
  /// 비우지 않으면 같은 시간을 다시 요청할 때 값이 바뀌지 않아 스크롤하지 않는다
  void _consumeScrollToTime() {
    final time = ref.read(scrollToTimeTriggerProvider);
    if (time == null) return;
    _scrollToTime(time);
    ref.read(scrollToTimeTriggerProvider.notifier).clear();
  }

  DateTime _dateForPage(int page) {
    return calendarStart.add(Duration(days: page));
  }

  /// 화면에 보이는 3일 각각의 종일 이벤트 수.
  ///
  /// [allDayCountByDate]는 [buildEventsFromReservations]가 미리 만들어 둔 맵이다 —
  /// build마다(핀치 줌 중에는 매 프레임) 전체 이벤트를 다시 스캔하지 않기 위함.
  List<int> _visibleAllDayCounts(Map<DateTime, int> allDayCountByDate) {
    return [
      for (int i = 0; i < threeDayVisibleColumnCount; i++)
        allDayCountByDate[DateUtils.dateOnly(_dateForPage(_visiblePage + i))] ??
            0,
    ];
  }

  void _toggleAllDayExpanded() {
    setState(() => _isAllDayExpanded = !_isAllDayExpanded);
  }

  /// 종일 행 높이가 바뀐 뒤 수직 오프셋을 유효 범위로 되돌린다.
  ///
  /// `maxScrollExtent = hourHeight * 24 - viewport` 이므로:
  /// - 펼침(행 커짐) → viewport 축소 → maxScrollExtent 증가 → 기존 오프셋은 그대로 유효
  /// - 접힘(행 작아짐) → viewport 확대 → maxScrollExtent 감소 → 기존 오프셋이 범위를 벗어날 수 있음
  ///
  /// 즉 실제로 보정이 필요한 쪽은 접힘이다. 방향에 관계없이 호출해도 무해하므로
  /// 양방향 전환 완료 시점에 모두 실행한다.
  void _clampVerticalOffsetToExtent() {
    // 모든 날짜 열의 TimeGrid는 콘텐츠 높이(hourHeight * 24)와 viewport가 동일하므로
    // maxScrollExtent도 같다 → 붙어 있는 첫 컨트롤러 하나만 확인하면 충분하다.
    for (final ctrl in _dayScrollControllers.values) {
      if (!ctrl.hasClients) continue;
      final clamped = _currentVerticalOffset.clamp(
        0.0,
        ctrl.position.maxScrollExtent,
      );
      if (clamped != _currentVerticalOffset) {
        _currentVerticalOffset = clamped;
        _syncAllScrollControllers(clamped);
      }
      return;
    }
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    // 탭에 다시 들어오면 다시 빌드해 오늘 날짜를 새로 구한다. 앱을 켠 채 자정을 넘길 수 있다
    TabScope.isActiveOf(context);

    final hourHeight = ref.watch(
      homeCalendarControllerProvider.select((s) => s.hourHeight),
    );
    // 예약은 selectedStartDate 기준 과거 1달 + 현재 + 미래 2달 = 4개월 선로드
    // → 월간 캘린더 스크롤 시 예약 사라짐 방지 + 인접 달 즉시 표시
    final (prevMonth, currMonth, nextMonth, next2Month) = ref.watch(
      homeCalendarControllerProvider.select((s) {
        final y = s.selectedStartDate.year;
        final m = s.selectedStartDate.month;
        return (
          DateTime(y, m - 1, 1),
          DateTime(y, m, 1),
          DateTime(y, m + 1, 1),
          DateTime(y, m + 2, 1),
        );
      }),
    );
    final reservationsList = visibleReservationsOf([
      for (final month in [prevMonth, currMonth, nextMonth, next2Month])
        ref.watch(homeReservationsProvider(month)).value?.reservations,
    ], selectedStoreIds: ref.watch(homeStoreFilterControllerProvider));
    final (allEvents, reservationsMap, allDayCountByDate) =
        buildEventsFromReservations(reservationsList);
    // 종일 행 높이는 보이는 3일이 공유 — 열마다 다르면 행이 어긋난다.
    final allDayCounts = _visibleAllDayCounts(allDayCountByDate);
    final hasAllDayOverflow = allDayCounts.any((count) => count >= 2);
    final allDayRowHeightShared = allDayRowHeightFor(
      dayCounts: allDayCounts,
      isExpanded: _isAllDayExpanded,
    );
    final holidays = ref.watch(
      holidayCalendarControllerProvider.select((s) => s.calendar),
    );
    final storeInfos = ref.watch(
      currentUserProvider.select((async) => async.value?.memberStoreInfos),
    );
    final filtered = storeInfos
        // 예약을 옮겨 갈 수 있는 점포. 삭제 예정 점포로는 옮길 수 없다
        ?.where((info) => info.canWriteReservations)
        .map((info) => info.toStoreSummary())
        .toList();
    // 빈 리스트면 null로 전달 → detail modal의 ?? fallback 작동
    final availableStores = (filtered == null || filtered.isEmpty)
        ? null
        : filtered;

    // 오늘 버튼 → 현재 시간 스크롤
    // animateToPage 진행 중이면 완료 후 실행 (스크롤 위치 경쟁 방지)
    ref.listen(scrollToCurrentTimeTriggerProvider, (prev, next) {
      if (prev == next) return;
      if (_isPageAnimating) {
        _scrollToCurrentTimePending = true;
      } else {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _scrollToCurrentTime(),
        );
      }
    });

    // isContinuation 탭 → 해당 시간으로 스크롤. 페이지를 넘기는 중이면 완료 후 실행한다.
    // 여기서 듣고 있어야 그때까지 값이 남는다 (autoDispose)
    ref.listen(scrollToTimeTriggerProvider, (_, next) {
      if (next == null || _isPageAnimating) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _consumeScrollToTime();
      });
    });

    // 처음 스크롤할 때는 저장된 확대 배율을 아직 읽지 못해 기본 높이로 계산한다. 읽은 뒤의
    // 높이로 다시 맞춘다
    ref.listen(sharedPreferencesProvider, (prev, next) {
      if (!next.hasValue || (prev?.hasValue ?? false)) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _currentVerticalOffset != _initialVerticalOffset) {
          return;
        }
        _scrollToCurrentTime();
      });
    });

    // 외부 날짜 변경 → PageView 동기화 (애니메이션 정책 분기)
    ref.listen(
      homeCalendarControllerProvider.select((s) => s.selectedStartDate),
      (prev, next) {
        if (prev == next) return;
        final targetPage = next.difference(calendarStart).inDays;
        if (!_pageController.hasClients ||
            _pageController.page?.round() == targetPage) {
          return;
        }
        final kind = ref
            .read(homeCalendarControllerProvider.notifier)
            .consumeThreeDayTransition();
        if (kind == CalendarTransitionKind.animate) {
          _isPageAnimating = true;
          _pageController
              .animateToPage(
                targetPage,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              )
              .then((_) {
                if (mounted) {
                  _isPageAnimating = false;
                  // 도착 페이지에서 날짜 동기화
                  ref
                      .read(homeCalendarControllerProvider.notifier)
                      .selectDateFromSwipe(_dateForPage(targetPage));
                  // 애니메이션 중 예약된 scrollToCurrentTime 실행
                  if (_scrollToCurrentTimePending) {
                    _scrollToCurrentTimePending = false;
                    _scrollToCurrentTime();
                  }
                  // isContinuation 탭 → 해당 시간으로 수직 스크롤
                  _consumeScrollToTime();
                }
              });
        } else {
          _pageController.jumpToPage(targetPage);
        }
      },
    );

    // GestureDetector를 최상위로 배치 → 시간 열 포함 전체 영역에서 핀치 줌 인식
    // Stack으로 감싸서 수직 구분선을 Positioned overlay로 렌더링 (Row-level SizedBox 제거)
    return GestureDetector(
      onScaleStart: (_) {
        _baseHourHeight = ref.read(homeCalendarControllerProvider).hourHeight;
      },
      onScaleUpdate: (details) {
        if (details.pointerCount < 2) return;
        final oldHeight = ref.read(homeCalendarControllerProvider).hourHeight;
        final newHeight = (_baseHourHeight * details.scale).clamp(
          minHourHeight,
          maxHourHeight,
        );
        if (oldHeight > 0 && newHeight != oldHeight) {
          double viewportH = 600;
          if (_timeColumnScrollController.hasClients) {
            viewportH = _timeColumnScrollController.position.viewportDimension;
          }
          final rawOffset = _currentVerticalOffset * (newHeight / oldHeight);
          final maxOffset = (newHeight * 24 - viewportH).clamp(
            0.0,
            double.infinity,
          );
          final newOffset = rawOffset.clamp(0.0, maxOffset);
          _currentVerticalOffset = newOffset;
          _syncAllScrollControllers(newOffset);
        }
        unawaited(
          ref
              .read(homeCalendarControllerProvider.notifier)
              .updateHourHeight(newHeight),
        );
      },
      child: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 고정 시간 열 ──────────────────────────────
              SizedBox(
                width: timeColumnWidth,
                child: Column(
                  children: [
                    // 헤더 높이 공백
                    SizedBox(height: threeDayHeaderHeight),
                    Container(
                      height: calendarDividerThickness,
                      color: context.separator,
                    ),
                    // "종일" 레이블 (겹침이 있으면 접기/펼치기 버튼으로 전환)
                    AnimatedContainer(
                      duration: allDayExpandDuration,
                      curve: Curves.easeOut,
                      height: allDayRowHeightShared,
                      // 토글은 시간 열 전체를 터치 영역으로 쓰고, 아이콘만 우측에 붙는다
                      alignment: AlignmentDirectional.topStart,
                      onEnd: _clampVerticalOffsetToExtent,
                      child: hasAllDayOverflow
                          ? _AllDayToggleButton(
                              isExpanded: _isAllDayExpanded,
                              onTap: _toggleAllDayExpanded,
                            )
                          : SizedBox(
                              width: timeColumnWidth,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  '종일',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(color: context.secondaryLabel),
                                ),
                              ),
                            ),
                    ),
                    Container(
                      height: calendarDividerThickness,
                      color: context.separator,
                    ),
                    // 시간 레이블 + 캡슐 (수직 스크롤, 사용자 드래그 불가)
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _timeColumnScrollController,
                        physics: const NeverScrollableScrollPhysics(),
                        child: SizedBox(
                          height: hourHeight * 24,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // 시간 레이블 (1~23시)
                              // FractionalTranslation(-0.5) → 레이블 중앙이 구분선 y와 정확히 일치
                              for (int hour = 1; hour < 24; hour++)
                                Positioned(
                                  top: hourHeight * hour,
                                  right: 2,
                                  child: FractionalTranslation(
                                    translation: const Offset(0, -0.5),
                                    child: Text(
                                      '${hour.toString().padLeft(2, '0')}:00',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: context.secondaryLabel,
                                          )
                                          .tabularFigures,
                                    ),
                                  ),
                                ),
                              // 현재 시간 캡슐: 구분선보다 나중에 paint → 구분선 위에 렌더링
                              CurrentTimeCapsule(hourHeight: hourHeight),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── 날짜 열 영역 ──────────────────────────────
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  physics: const PageScrollPhysics(),
                  // padEnds: false → 현재 페이지가 왼쪽 첫 번째 열에 표시됨 (오늘이 맨 왼쪽)
                  padEnds: false,
                  onPageChanged: (index) {
                    _evictDistantControllers(index);
                    // 보이는 날짜가 바뀌면 종일 행 높이도 다시 계산된다
                    if (_visiblePage != index) {
                      setState(() => _visiblePage = index);
                    }
                    // 스냅 애니메이션 완료 후 모든 컨트롤러 스크롤 위치 교정
                    // onPageChanged는 스냅 중간(0.5 경계)에 발화하므로 새로 진입하는
                    // 페이지의 컨트롤러가 stale offset으로 잠깐 보이는 현상 방지
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        _syncAllScrollControllers(_currentVerticalOffset);
                      }
                    });
                    // animateToPage 중에는 중간 페이지 날짜 변경 건너뜀
                    // → monthly 캘린더가 중간 달을 순차 표시하는 현상 방지
                    if (_isPageAnimating) return;
                    ref
                        .read(homeCalendarControllerProvider.notifier)
                        .selectDateFromSwipe(_dateForPage(index));
                  },
                  itemBuilder: (context, index) {
                    // itemCount로 끝을 정하면 열 너비가 나누어떨어지지 않는 화면에서
                    // 2만 페이지 가까이 쌓인 소수점 오차가 Flutter의 assert에 걸린다
                    if (index >= _pageCount) return null;
                    final date = _dateForPage(index);
                    // Stack + Positioned(right border) → 헤더 행 아래부터만 right border 표시
                    return Stack(
                      children: [
                        Column(
                          children: [
                            // 요일/일자 헤더
                            SizedBox(
                              height: threeDayHeaderHeight,
                              child: _DayHeaderCell(
                                date: date,
                                isToday: _isToday(date),
                                kind: calendarDayKindOf(date, holidays),
                              ),
                            ),
                            Container(
                              height: calendarDividerThickness,
                              color: context.separator,
                            ),
                            // 종일 이벤트 셀 (높이는 보이는 3일이 공유)
                            AnimatedContainer(
                              duration: allDayExpandDuration,
                              curve: Curves.easeOut,
                              height: allDayRowHeightShared,
                              alignment: Alignment.topCenter,
                              child: AllDayCell(
                                events: eventsForDate(
                                  allEvents,
                                  date,
                                  allDay: true,
                                ),
                                reservations: reservationsMap,
                                onOpenDetailModal: (r) => widget
                                    .onOpenDetailModal(r, availableStores),
                                isInteractionBlocked:
                                    widget.isInteractionBlocked,
                                isExpanded: _isAllDayExpanded,
                              ),
                            ),
                            Container(
                              height: calendarDividerThickness,
                              color: context.separator,
                            ),
                            // 이벤트 그리드 (수직 스크롤)
                            // 핀치 줌은 ThreeDayCalendar 최상위 GestureDetector에서 처리
                            Expanded(
                              child: TimeGrid(
                                scrollController: _controllerForPage(index),
                                isToday: _isToday(date),
                                events: eventsForDate(
                                  allEvents,
                                  date,
                                  allDay: false,
                                ),
                                reservations: reservationsMap,
                                onOpenDetailModal: (r) => widget
                                    .onOpenDetailModal(r, availableStores),
                                isInteractionBlocked:
                                    widget.isInteractionBlocked,
                              ),
                            ),
                          ],
                        ),
                        // 헤더(28px) + 헤더구분선(0.5px) 아래부터 right border
                        Positioned(
                          top: threeDayHeaderHeight + calendarDividerThickness,
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: calendarDividerThickness,
                            color: context.separator,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
          // ── 시간열↔날짜열 수직 구분선 (Positioned overlay) ──────────
          // Row-level SizedBox(0.5) 제거 → Positioned overlay로 항상 최상단에 렌더링
          // 헤더(28px) + 헤더구분선(0.5px) 아래부터 시작, 종일 행 포함 전체 하단까지 표시
          Positioned(
            left: timeColumnWidth,
            top: threeDayHeaderHeight + calendarDividerThickness,
            bottom: 0,
            child: SizedBox(
              width: calendarDividerThickness,
              child: ColoredBox(color: context.separator),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── 종일 행 접기/펼치기 버튼 ───────────────────────────────────────────────

/// 시간 열의 "종일" 자리에 표시되는 토글. 겹친 종일 예약이 있을 때만 노출된다.
class _AllDayToggleButton extends StatelessWidget {
  const _AllDayToggleButton({required this.isExpanded, required this.onTap});

  final bool isExpanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Semantics(
        button: true,
        label: isExpanded ? '종일 예약 접기' : '종일 예약 펼치기',
        // 아이콘(14px)만으로는 터치 영역이 너무 좁다 — 시간 열 폭 전체를 히트 영역으로.
        child: SizedBox(
          width: timeColumnWidth,
          height: allDayToggleHitHeight,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(top: 2, end: 2),
            child: Align(
              alignment: AlignmentDirectional.topEnd,
              child: Icon(
                CupertinoIcons.chevron_up_chevron_down,
                size: allDayToggleIconSize,
                color: context.secondaryLabel,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── 헤더 셀 ────────────────────────────────────────────────────────────────

class _DayHeaderCell extends StatelessWidget {
  const _DayHeaderCell({
    required this.date,
    required this.isToday,
    required this.kind,
  });

  final DateTime date;
  final bool isToday;
  final CalendarDayKind kind;

  static const _weekdayLabels = ['월', '화', '수', '목', '금', '토', '일'];
  String get _weekdayLabel => _weekdayLabels[date.weekday - 1];

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            _weekdayLabel,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: isToday ? context.label : _dayColor(context)),
          ),
          const SizedBox(width: 4),
          _buildDayNumber(context),
        ],
      ),
    );
  }

  Color _dayColor(BuildContext context) => switch (kind) {
    CalendarDayKind.sundayOrHoliday => context.systemRed,
    CalendarDayKind.saturday => context.systemBlue,
    CalendarDayKind.weekday => context.secondaryLabel,
  };

  Widget _buildDayNumber(BuildContext context) {
    final dayText = date.day.toString();
    if (isToday) {
      return Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: context.label,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          dayText,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: context.systemBackground),
        ),
      );
    }
    return Text(
      dayText,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: _dayColor(context)),
    );
  }
}
