import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:studio_chance/common/exceptions/reservation_exceptions.dart';
import 'package:studio_chance/domain/entities/holiday_calendar.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/use_cases/holiday_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/reservation_use_case_provider.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/commons/widgets/app_toast.dart';
import 'package:studio_chance/presentation/commons/widgets/store_color_dot.dart';
import 'package:studio_chance/presentation/home/screens/payment_instruction_screen.dart';
import 'package:studio_chance/presentation/home/widgets/home_tab_bar.dart';
import 'package:studio_chance/presentation/home/widgets/monthly_calendar/monthly_calendar.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/current_time_indicator.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_create_modal.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/three_day_calendar.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/time_grid.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/home_calendar_controller.dart';
import 'package:studio_chance/presentation/providers/home_reservation_actions_controller.dart';
import 'package:studio_chance/presentation/providers/home_reservations_provider.dart';
import 'package:studio_chance/presentation/providers/hour_height_preference_provider.dart';
import 'package:studio_chance/router/app_router.dart';
import 'package:studio_chance/router/router_path.dart';

import '../../../helpers/fake_entities.dart';
import '../../../helpers/mocks.dart';

/// 홈을 열면 오늘과 가까운 달의 예약과 올해·내년의 공휴일을 미리 불러온다. 언제 실행해도 겹치지
/// 않도록 지난 해를 쓴다
const _farYear = 2011;

/// 탭을 옮겨도 홈이 살아 있을 때의 동작
void main() {
  late GoRouter router;
  late ProviderContainer container;

  /// 예약 창을 열기 전에 받는 공간 목록
  late Completer<Either<Exception, List<SpaceOption>?>> spaces;

  /// 예약 삭제 결과
  late Completer<Either<Exception, void>> deletion;

  /// 새 예약의 저장 결과. 겹쳐도 저장하기로 하기 전의 결과다
  late Completer<Either<Exception, Reservation>> creation;

  /// 예약을 구독할 때마다 부른다
  late Stream<List<Reservation>> Function(String storeId, DateTime month)
  watchReservations;

  /// 공휴일을 조회한 연도
  late Set<int> holidayYears;

  /// 공휴일을 읽지 못하는 상태인지
  late bool isHolidayOffline;

  setUpAll(() => registerFallbackValue(FakeReservation()));

  setUp(() {
    watchReservations = (_, _) => Stream.value([]);
    holidayYears = {};
    isHolidayOffline = false;
  });

  /// [settle]이 false면 첫 화면만 그린다. 토스트는 pumpAndSettle을 하는 동안 사라진다
  Future<void> pumpHome(
    WidgetTester tester, {
    User? user,
    bool settle = true,
    double height = 1600,
    Future<SharedPreferences>? preferences,
  }) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = Size(400, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    spaces = Completer();
    deletion = Completer();
    creation = Completer();
    final holidayUseCase = MockHolidayUseCase();
    when(() => holidayUseCase.getHolidayCalendar(years: any(named: 'years')))
        .thenAnswer((invocation) async {
          holidayYears.addAll(invocation.namedArguments[#years] as Set<int>);
          return isHolidayOffline
              ? left(Exception('네트워크 오류'))
              : right(const HolidayCalendar());
        });
    final storeUseCase = MockStoreUseCase();
    when(() => storeUseCase.getSpaceOptions(any()))
        .thenAnswer((_) => spaces.future);
    final reservationUseCase = MockReservationUseCase();
    when(
      () => reservationUseCase.watchReservationsByDateRange(
        storeId: any(named: 'storeId'),
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    ).thenAnswer(
      (invocation) => watchReservations(
        invocation.namedArguments[#storeId] as String,
        invocation.namedArguments[#start] as DateTime,
      ),
    );
    when(
      () => reservationUseCase.createReservation(
        reservation: any(named: 'reservation'),
        allowOverlap: any(named: 'allowOverlap'),
      ),
    ).thenAnswer((_) => creation.future);
    when(
      () => reservationUseCase.deleteReservation(
        storeId: any(named: 'storeId'),
        reservationId: any(named: 'reservationId'),
      ),
    ).thenAnswer((_) => deletion.future);

    final rootNavigatorKey = GlobalKey<NavigatorState>();
    router = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: SCRoute.home.path,
      routes: [
        tabsRoute([
          homeRoute(rootNavigatorKey: rootNavigatorKey),
          GoRoute(
            path: SCRoute.myPage.path,
            builder: (_, _) => const Scaffold(
              body: Text('마이페이지 화면'),
              bottomNavigationBar: HomeTabBar(),
            ),
          ),
        ]),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((ref) async => user ?? fakeUser),
          holidayUseCaseProvider.overrideWithValue(holidayUseCase),
          storeUseCaseProvider.overrideWithValue(storeUseCase),
          reservationUseCaseProvider.overrideWithValue(reservationUseCase),
          if (preferences != null)
            sharedPreferencesProvider.overrideWith((ref) => preferences),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          builder: (_, child) => ToastHost(child: child!),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
    container = ProviderScope.containerOf(
      tester.element(find.byType(HomeTabBar)),
    );
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(of: find.byType(HomeTabBar), matching: find.text(label)),
    );
    await tester.pumpAndSettle();
  }

  void reopenApp(WidgetTester tester) {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  final addButton = find.byIcon(CupertinoIcons.plus);
  final modal = find.byType(ReservationCreateModal, skipOffstage: false);

  testWidgets('다른 탭에 다녀와도 보던 날짜와 월간 캘린더가 그대로다', (tester) async {
    await pumpHome(tester);
    final day = DateTime(2031, 3, 15);
    container.read(homeCalendarControllerProvider.notifier)
      ..selectDateFromPicker(day)
      ..toggleMonthlyCalendar();
    await tester.pumpAndSettle();
    expect(find.text('2031년 3월'), findsOneWidget);

    await openTab(tester, '마이페이지');
    expect(find.text('마이페이지 화면'), findsOneWidget);
    await openTab(tester, '홈');

    expect(find.text('2031년 3월'), findsOneWidget);
    final state = container.read(homeCalendarControllerProvider);
    expect(state.selectedStartDate, day);
    expect(state.isMonthlyCalendarVisible, isTrue);
  });

  testWidgets('월간 캘린더를 펼친 동안만 보고 있는 달의 앞뒤 두 달까지 예약을 불러온다', (tester) async {
    await pumpHome(tester);
    final calendar = container.read(homeCalendarControllerProvider.notifier)
      ..selectDateFromPicker(DateTime(_farYear, 3, 15));
    await tester.pumpAndSettle();
    final loaded = <DateTime>{};
    watchReservations = (_, month) {
      loaded.add(month);
      return Stream.value([]);
    };

    // 접혀 있으면 달을 넘겨도 3일 캘린더가 불러온 2~5월에서 늘지 않는다
    calendar.setDisplayedMonth(DateTime(_farYear, 9));
    await tester.pumpAndSettle();
    expect(loaded, isEmpty);

    calendar.toggleMonthlyCalendar();
    await tester.pumpAndSettle();
    expect(loaded, {for (var m = 7; m <= 11; m++) DateTime(_farYear, m)});

    loaded.clear();
    await tester.fling(
      find.byType(MonthlyCalendar),
      const Offset(-300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('$_farYear년 10월'), findsOneWidget);
    expect(loaded, {DateTime(_farYear, 12)});
  });

  testWidgets('월간 캘린더의 점은 점포 3곳까지 그리고 더 있으면 +를 붙인다', (tester) async {
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, 15);
    watchReservations = (storeId, month) => Stream.value([
      if (month == DateTime(now.year, now.month))
        fakeReservation.copyWith(
          id: storeId,
          storeSummary: fakeStoreSummary.copyWith(id: storeId),
          startTime: day.add(const Duration(hours: 10)),
          endTime: day.add(const Duration(hours: 11)),
        ),
    ]);
    User userWith(int storeCount) => fakeUser.copyWith(
      storeInfos: [
        for (var i = 0; i < storeCount; i++)
          fakeUser.storeInfos.first.copyWith(id: 'store-$i'),
      ],
    );
    Finder inMonthly(Finder matching) =>
        find.descendant(of: find.byType(MonthlyCalendar), matching: matching);

    for (final (storeCount, hasMore) in [(3, false), (4, true)]) {
      await pumpHome(tester, user: userWith(storeCount));
      container
          .read(homeCalendarControllerProvider.notifier)
          .toggleMonthlyCalendar();
      await tester.pumpAndSettle();

      expect(inMonthly(find.byType(StoreColorDot)), findsNWidgets(3));
      expect(
        inMonthly(find.byIcon(CupertinoIcons.plus)),
        hasMore ? findsOneWidget : findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('보고 있는 연도의 공휴일을 불러온다', (tester) async {
    await pumpHome(tester);
    final calendar = container.read(homeCalendarControllerProvider.notifier);

    calendar.selectDateFromPicker(DateTime(_farYear, 5, 15));
    await tester.pumpAndSettle();
    expect(holidayYears, contains(_farYear));
    expect(holidayYears, isNot(contains(_farYear + 1)));

    // 12월 달력에는 다음 해 1월, 1월 달력에는 전년 12월의 날짜도 보인다
    calendar.setDisplayedMonth(DateTime(_farYear, 12));
    await tester.pumpAndSettle();
    expect(holidayYears, contains(_farYear + 1));
    calendar.setDisplayedMonth(DateTime(_farYear + 9));
    await tester.pumpAndSettle();
    expect(holidayYears, containsAll([_farYear + 8, _farYear + 9]));
  });

  group('불러오지 못한 공휴일은', () {
    final thisYear = DateTime.now().year;

    Future<void> failToLoad(WidgetTester tester) async {
      isHolidayOffline = true;
      await pumpHome(tester);
      expect(holidayYears, containsAll([thisYear, thisYear + 1]));
      holidayYears.clear();
      isHolidayOffline = false;
    }

    testWidgets('앱을 다시 열면 다시 불러온다', (tester) async {
      await failToLoad(tester);

      reopenApp(tester);
      await tester.pumpAndSettle();
      expect(holidayYears, containsAll([thisYear, thisYear + 1]));

      // 불러온 연도는 다시 조회하지 않는다
      holidayYears.clear();
      reopenApp(tester);
      await tester.pumpAndSettle();
      expect(holidayYears, isEmpty);
    });

    testWidgets('다른 탭에 다녀오면 다시 불러온다', (tester) async {
      await failToLoad(tester);

      await openTab(tester, '마이페이지');
      expect(holidayYears, isEmpty);
      await openTab(tester, '홈');
      expect(holidayYears, containsAll([thisYear, thisYear + 1]));
    });
  });

  group('달력이 다루는 범위의 끝에서', () {
    // 끝에서 iOS는 튕기고 Android는 멈춘다
    final scrollPlatforms = TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    });

    Future<void> showDay(WidgetTester tester, DateTime day) async {
      await pumpHome(tester);
      container.read(homeCalendarControllerProvider.notifier)
        ..selectDateFromPicker(day)
        ..toggleMonthlyCalendar();
      await tester.pumpAndSettle();
    }

    HomeCalendarState calendar() =>
        container.read(homeCalendarControllerProvider);

    Finder dayIn(Type type, String day) =>
        find.descendant(of: find.byType(type), matching: find.text(day));

    testWidgets('월간 캘린더가 더 넘어가지 않는다', (tester) async {
      await showDay(tester, DateTime(2050, 12, 15));
      await tester.fling(
        find.byType(MonthlyCalendar),
        const Offset(-300, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(calendar().displayedMonth, DateTime(2050, 12));

      container
          .read(homeCalendarControllerProvider.notifier)
          .selectDateFromPicker(DateTime(2004, 1, 15));
      await tester.pumpAndSettle();
      await tester.fling(
        find.byType(MonthlyCalendar),
        const Offset(300, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(calendar().displayedMonth, DateTime(2004));
    }, variant: scrollPlatforms);

    testWidgets('3일 캘린더가 더 넘어가지 않는다', (tester) async {
      await showDay(tester, DateTime(2050, 12, 29));
      await tester.fling(
        find.byType(ThreeDayCalendar),
        const Offset(-300, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(calendar().selectedStartDate, DateTime(2050, 12, 29));

      container
          .read(homeCalendarControllerProvider.notifier)
          .selectDateFromPicker(DateTime(2004));
      await tester.pumpAndSettle();
      await tester.fling(
        find.byType(ThreeDayCalendar),
        const Offset(300, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(calendar().selectedStartDate, DateTime(2004));
    }, variant: scrollPlatforms);

    testWidgets('마지막 날을 누르면 그날까지 보이는 사흘로 간다', (tester) async {
      await showDay(tester, DateTime(2050, 12, 15));
      await tester.tap(dayIn(MonthlyCalendar, '31'));
      await tester.pumpAndSettle();

      expect(calendar().selectedStartDate, DateTime(2050, 12, 29));
      expect(dayIn(ThreeDayCalendar, '31'), findsOneWidget);
    });

    testWidgets('범위 밖의 날짜는 눌러도 움직이지 않는다', (tester) async {
      await showDay(tester, DateTime(2050, 12, 15));
      // 2050년 12월 달력의 마지막 칸은 2051년 1월 7일이다
      await tester.tap(dayIn(MonthlyCalendar, '7').last);
      await tester.pumpAndSettle();

      expect(calendar().selectedStartDate, DateTime(2050, 12, 15));
      expect(calendar().displayedMonth, DateTime(2050, 12));
    });
  });

  group('3일 캘린더의 시간 스크롤은', () {
    ScrollPosition position(WidgetTester tester) => tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(TimeGrid).first,
            matching: find.byType(Scrollable),
          ),
        )
        .position;

    /// [hour]시가 화면에 보이는지
    bool isHourVisible(WidgetTester tester, int hour) {
      final y =
          container.read(homeCalendarControllerProvider).hourHeight * hour;
      final ScrollPosition(:pixels, :viewportDimension) = position(tester);
      return pixels <= y && y <= pixels + viewportDimension;
    }

    Future<void> scrollBy(WidgetTester tester, double dy) async {
      await tester.drag(find.byType(TimeGrid).first, Offset(0, dy));
      await tester.pumpAndSettle();
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (final (name, startDaysAgo, tappedColumn) in [
      ('다른 날짜로 넘어간 뒤', 4, 0),
      ('원래 날짜가 이미 보여도', 0, 1),
    ]) {
      testWidgets('이어지는 칸을 누르면 $name 시작 시각을 보여준다', (tester) async {
        final reservation = fakeReservation.copyWith(
          startTime: DateTime(
            today.year,
            today.month,
            today.day - startDaysAgo,
            1,
          ),
          endTime: DateTime(today.year, today.month, today.day + 3),
        );
        watchReservations = (_, _) => Stream.value([reservation]);
        await pumpHome(tester, height: 800);
        await scrollBy(tester, -1000);
        expect(isHourVisible(tester, 1), isFalse);

        await tester.tapAt(
          tester.getCenter(find.byType(TimeGrid).at(tappedColumn)),
        );
        // 공간 목록을 기다리는 표시가 뜨기 전까지만 본다
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }

        expect(
          container.read(homeCalendarControllerProvider).selectedStartDate,
          DateUtils.dateOnly(reservation.startTime),
        );
        expect(isHourVisible(tester, 1), isTrue);

        router.go(SCRoute.myPage.path);
        await tester.pump();
        spaces.complete(right([]));
        await tester.pumpAndSettle();
      });
    }

    testWidgets('애니메이션 없이 날짜를 옮겨도, 같은 시각을 다시 요청해도 움직인다', (tester) async {
      await pumpHome(tester, height: 800);
      final time = DateTime(2031, 3, 15, 1);
      for (var i = 0; i < 2; i++) {
        await scrollBy(tester, -1000);
        expect(isHourVisible(tester, 1), isFalse);

        container
            .read(homeCalendarControllerProvider.notifier)
            .selectDate(time);
        container.read(scrollToTimeTriggerProvider.notifier).trigger(time);
        await tester.pumpAndSettle();
        expect(isHourVisible(tester, 1), isTrue);
      }
    });

    group('끝을 넘겨 튕기는 동안', () {
      late StreamController<List<Reservation>> reservations;

      setUp(() {
        reservations = StreamController.broadcast();
        watchReservations = (_, _) => reservations.stream;
      });
      tearDown(() => reservations.close());

      for (final (name, rebuild) in <(String, void Function(WidgetTester))>[
        (
          '분이 바뀌어도',
          // 분 타이머는 실제 시각에 맞춰 만료돼, 타이머가 하는 재빌드만 직접 일으킨다
          (tester) {
            for (final line in find.byType(CurrentTimeLine).evaluate()) {
              line.markNeedsBuild();
            }
          },
        ),
        ('예약이 새로 와도', (_) => reservations.add([fakeReservation])),
      ]) {
        for (final (edge, dy) in [('맨 아래', -1000.0), ('맨 위', 1000.0)]) {
          testWidgets('$name $edge에 멈춘다', (tester) async {
            await pumpHome(tester, height: 800);
            await tester.drag(find.byType(TimeGrid).first, Offset(0, dy));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 100));
            expect(position(tester).outOfRange, isTrue);

            rebuild(tester);
            await tester.pumpAndSettle();

            final ScrollPosition(:pixels, :minScrollExtent, :maxScrollExtent) =
                position(tester);
            expect(pixels, dy < 0 ? maxScrollExtent : minScrollExtent);
          });
        }
      }
    });

    group('앱을 켠 뒤 저장된 확대 배율을 읽으면', () {
      late Completer<SharedPreferences> preferences;

      Future<void> loadPreferences(WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({
          'hour_height_preference': 72.0,
        });
        preferences.complete(await SharedPreferences.getInstance());
        await tester.pumpAndSettle();
        expect(container.read(homeCalendarControllerProvider).hourHeight, 72);
      }

      testWidgets('오늘 버튼을 누른 것과 같은 위치로 맞춘다', (tester) async {
        preferences = Completer();
        // 화면이 낮을수록 자정 직후에도 맨 위가 아닌 곳으로 스크롤한다
        await pumpHome(tester, height: 300, preferences: preferences.future);
        final initial = position(tester).pixels;
        await loadPreferences(tester);
        final loaded = position(tester).pixels;

        final now = DateTime.now();
        final centered =
            72 * (now.hour + now.minute / 60) -
            position(tester).viewportDimension / 2;
        if (centered < 3) {
          markTestSkipped('자정 직후에는 배율과 관계없이 맨 위라 다시 맞췄는지 알 수 없다');
          return;
        }
        expect(loaded, greaterThan(initial));

        container.read(homeCalendarControllerProvider.notifier).goToToday();
        await tester.pumpAndSettle();
        // 그 사이 1분이 지날 수 있다
        expect(loaded, closeTo(position(tester).pixels, 3));
      });

      testWidgets('이미 스크롤했으면 옮기지 않는다', (tester) async {
        preferences = Completer();
        await pumpHome(tester, height: 800, preferences: preferences.future);
        // 어느 시각에 실행해도 처음 위치와 다르도록 양 끝을 거친다
        await scrollBy(tester, -1000);
        await scrollBy(tester, 100);
        final scrolled = position(tester).pixels;

        await loadPreferences(tester);
        expect(position(tester).pixels, scrolled);
      });
    });
  });

  testWidgets('예약 창을 준비하는 동안 탭을 옮기면 열지 않는다', (tester) async {
    await pumpHome(tester);
    await tester.tap(addButton);
    await tester.pump();
    await openTab(tester, '마이페이지');

    spaces.complete(right([]));
    await tester.pumpAndSettle();
    expect(modal, findsNothing);

    // 돌아와서 다시 누르면 열린다
    await openTab(tester, '홈');
    expect(modal, findsNothing);
    await tester.tap(addButton);
    await tester.pumpAndSettle();
    expect(modal, findsOneWidget);
  });

  testWidgets('알림을 눌러 마이페이지로 가도 쓰던 예약 창이 홈에 남는다', (tester) async {
    await pumpHome(tester);
    spaces.complete(right([]));
    await tester.tap(addButton);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '홍길동');

    router.go(SCRoute.myPage.path);
    await tester.pumpAndSettle();
    expect(find.byType(ReservationCreateModal), findsNothing);
    expect(find.bySubtype<AlertDialog>(), findsNothing);
    await openTab(tester, '홈');

    expect(find.byType(ReservationCreateModal), findsOneWidget);
    expect(find.text('홍길동'), findsOneWidget);
  });

  testWidgets('예약을 처리하는 동안 탭을 옮겨도 그 탭 위에 실패를 알린다', (tester) async {
    await pumpHome(tester);
    unawaited(
      container
          .read(homeReservationActionsControllerProvider.notifier)
          .deleteReservation(fakeReservation),
    );
    await tester.pump();
    await openTab(tester, '마이페이지');

    deletion.complete(left(Exception('네트워크 오류')));
    await tester.pumpAndSettle();

    expect(find.text('마이페이지 화면'), findsOneWidget);
    expect(find.text('오류'), findsOneWidget);
  });

  testWidgets('불러오지 못해 빈 예약은 다른 탭에 다녀오면 다시 불러온다', (tester) async {
    await pumpHome(tester);
    // 스스로 다시 연결하지 않는 오류
    watchReservations = (_, _) =>
        Stream.error(ReservationDataParsingException(message: '읽을 수 없는 예약'));
    container.invalidate(homeReservationsProvider);
    await tester.pumpAndSettle();
    final now = DateTime.now();
    final provider = homeReservationsProvider(DateTime(now.year, now.month));
    expect(container.read(provider).value?.reservations, isEmpty);

    watchReservations = (_, _) => Stream.value([fakeReservation]);
    await openTab(tester, '마이페이지');
    await openTab(tester, '홈');

    expect(container.read(provider).value?.reservations, [fakeReservation]);
  });

  group('예약을 불러오지 못했을 때', () {
    const failed = '테스트 점포의 예약을 불러오지 못했습니다';
    final userWith2Stores = fakeUser.copyWith(
      storeInfos: [
        fakeUser.storeInfos.first,
        fakeUser.storeInfos.first.copyWith(id: 'store-456', name: '두번째점포'),
      ],
    );

    Stream<List<Reservation>> failure() =>
        Stream.error(ReservationDataParsingException(message: '읽을 수 없는 예약'));

    /// 토스트가 떴다가 사라질 만큼 시간을 보내며 [message]가 떴는지 본다
    Future<bool> sawToast(
      WidgetTester tester, [
      String message = failed,
    ]) async {
      var seen = false;
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        seen = seen || find.text(message).evaluate().isNotEmpty;
      }
      expect(find.text(message), findsNothing);
      return seen;
    }

    testWidgets('점포 이름으로 알리고, 다른 점포의 예약이 바뀌어도 다시 알리지 않는다', (tester) async {
      final others = StreamController<List<Reservation>>.broadcast();
      addTearDown(others.close);
      watchReservations = (storeId, _) =>
          storeId == 'store-123' ? failure() : others.stream;
      await pumpHome(tester, user: userWith2Stores, settle: false);
      await tester.pump();
      others.add([]);
      expect(await sawToast(tester), isTrue);

      others.add([fakeReservation]);
      expect(await sawToast(tester), isFalse);
    });

    testWidgets('여러 점포면 한 번에 알린다', (tester) async {
      watchReservations = (_, _) => failure();
      await pumpHome(tester, user: userWith2Stores, settle: false);

      expect(await sawToast(tester, '테스트 점포 외 1곳의 예약을 불러오지 못했습니다'), isTrue);
    });

    testWidgets('미리 불러온 달의 실패는 그 달을 볼 때 알린다', (tester) async {
      await pumpHome(tester);
      watchReservations = (_, month) =>
          month == DateTime(_farYear, 5) ? failure() : Stream.value([]);
      final calendar = container.read(homeCalendarControllerProvider.notifier);
      calendar.selectDateFromPicker(DateTime(_farYear, 3, 15));
      expect(await sawToast(tester), isFalse);

      // 사흘 중 마지막 날이 5월이다
      calendar.selectDateFromPicker(DateTime(_farYear, 4, 29));
      expect(await sawToast(tester), isTrue);

      calendar.selectDateFromPicker(DateTime(_farYear, 4, 10));
      expect(await sawToast(tester), isFalse);
      calendar.selectDateFromPicker(DateTime(_farYear, 5, 10));
      expect(await sawToast(tester), isFalse);
    });

    testWidgets('월간 캘린더에서 보고 있는 달의 실패는 펼쳐져 있을 때 알린다', (tester) async {
      await pumpHome(tester);
      watchReservations = (_, month) =>
          month == DateTime(_farYear, 9) ? failure() : Stream.value([]);
      final calendar = container.read(homeCalendarControllerProvider.notifier)
        ..selectDateFromPicker(DateTime(_farYear, 3, 15));
      await tester.pumpAndSettle();
      calendar.setDisplayedMonth(DateTime(_farYear, 9));
      expect(await sawToast(tester), isFalse);

      calendar.toggleMonthlyCalendar();
      expect(await sawToast(tester), isTrue);
    });

    testWidgets('월간 캘린더가 미리 불러온 달의 실패는 그 달로 넘겼을 때 알린다', (tester) async {
      await pumpHome(tester);
      watchReservations = (_, month) =>
          month == DateTime(_farYear, 9) ? failure() : Stream.value([]);
      final calendar = container.read(homeCalendarControllerProvider.notifier)
        ..selectDateFromPicker(DateTime(_farYear, 3, 15))
        ..toggleMonthlyCalendar();
      await tester.pumpAndSettle();
      calendar.setDisplayedMonth(DateTime(_farYear, 8));
      expect(await sawToast(tester), isFalse);

      calendar.setDisplayedMonth(DateTime(_farYear, 9));
      expect(await sawToast(tester), isTrue);
    });

    testWidgets('다시 불러왔다가 또 실패하면 새로 알린다', (tester) async {
      final reservations = StreamController<List<Reservation>>.broadcast();
      addTearDown(reservations.close);
      watchReservations = (_, _) => reservations.stream;
      final error = ReservationDataParsingException(message: '읽을 수 없는 예약');
      await pumpHome(tester, settle: false);
      await tester.pump();
      reservations.addError(error);
      expect(await sawToast(tester), isTrue);

      reservations.add([fakeReservation]);
      expect(await sawToast(tester), isFalse);
      reservations.addError(error);
      expect(await sawToast(tester), isTrue);
    });

    testWidgets('홈에 다시 들어오면 또 알린다', (tester) async {
      watchReservations = (_, _) => failure();
      await pumpHome(tester);

      router.go(SCRoute.myPage.path);
      expect(await sawToast(tester), isFalse);
      router.go(SCRoute.home.path);
      expect(await sawToast(tester), isTrue);
    });

    testWidgets('앱을 다시 열면 홈을 보고 있을 때만 또 알린다', (tester) async {
      var subscriptions = 0;
      watchReservations = (_, _) {
        subscriptions++;
        return failure();
      };
      await pumpHome(tester);

      reopenApp(tester);
      expect(await sawToast(tester), isTrue);

      router.go(SCRoute.myPage.path);
      await tester.pumpAndSettle();
      subscriptions = 0;
      reopenApp(tester);
      expect(await sawToast(tester), isFalse);
      expect(subscriptions, 0);
    });
  });

  testWidgets('안내문을 연 채 알림을 눌러 떠나도 뒤로 가기가 듣는다', (tester) async {
    await pumpHome(tester);
    router.push(
      '${SCRoute.home.path}/${SCRoute.paymentInstruction.path}',
      extra: fakeReservation,
    );
    await tester.pumpAndSettle();
    expect(find.byType(PaymentInstructionScreen), findsOneWidget);

    router.go(SCRoute.myPage.path);
    await tester.pumpAndSettle();

    expect(find.byType(PaymentInstructionScreen), findsNothing);
    // 앱이 처리할 것이 없으므로 시스템이 앱을 내린다
    expect(await tester.binding.handlePopRoute(), isFalse);
  });

  group('예약을 저장하는 동안 알림을 눌러 떠나면', () {
    /// 예약 창에서 저장을 누르고 마이페이지로 가 승인 대기 모달 같은 창을 연다
    Future<void> saveAndLeave(WidgetTester tester) async {
      await pumpHome(tester);
      spaces.complete(right([SpaceOption.empty()]));
      await tester.tap(addButton);
      await tester.pumpAndSettle();
      // 예약자명·예약인원·전화번호를 채워야 저장할 수 있다
      for (final (index, text) in ['홍길동', '2', '01012345678'].indexed) {
        await tester.enterText(find.byType(TextField).at(index), text);
      }
      await tester.pumpAndSettle();
      await tester.tap(find.text('저장'));
      await tester.pump();
      expect(
        container.read(homeReservationActionsControllerProvider).isLoading,
        isTrue,
      );
      router.go(SCRoute.myPage.path);
      await tester.pumpAndSettle();
      unawaited(
        showModalBottomSheet<void>(
          context: router.routerDelegate.navigatorKey.currentContext!,
          builder: (_) => const Text('승인 대기 모달'),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> returnHome(WidgetTester tester) async {
      Navigator.of(tester.element(find.text('승인 대기 모달'))).pop();
      await tester.pumpAndSettle();
      await openTab(tester, '홈');
    }

    testWidgets('저장된 예약 창은 닫힌다', (tester) async {
      await saveAndLeave(tester);
      expect(modal, findsOneWidget);

      creation.complete(right(fakeReservation));
      await tester.pumpAndSettle();
      expect(find.text('승인 대기 모달'), findsOneWidget);

      await returnHome(tester);
      expect(modal, findsNothing);
    });

    testWidgets('겹치는 예약을 저장할지는 홈으로 돌아왔을 때 묻는다', (tester) async {
      await saveAndLeave(tester);
      final overlap = ReservationOverlapException(
        customerName: '김철수',
        overlapCount: 1,
      );

      creation.complete(left(overlap));
      await tester.pumpAndSettle();
      expect(find.text(overlap.title), findsNothing);

      await returnHome(tester);
      expect(find.text(overlap.title), findsOneWidget);
    });
  });
}
