import 'dart:async';
import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/common/enums/reservation_platform.dart';
import 'package:studio_chance/common/enums/reservation_status.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/common/enums/user_role.dart';
import 'package:studio_chance/common/exceptions/reservation_exceptions.dart';
import 'package:studio_chance/common/exceptions/user_exceptions.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/domain/entities/stats_reservation.dart';
import 'package:studio_chance/domain/entities/user.dart';
import 'package:studio_chance/domain/entities/user_store_info.dart';
import 'package:studio_chance/domain/use_cases/reservation_stats_use_case.dart';
import 'package:studio_chance/domain/use_cases/reservation_stats_use_case_provider.dart';
import 'package:studio_chance/presentation/home/widgets/home_tab_bar.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/router/app_router.dart';
import 'package:studio_chance/router/router_path.dart';

import '../../helpers/fake_entities.dart';
import '../../helpers/fake_reservation_stats_repository.dart';

void main() {
  late FakeReservationStatsRepository repository;
  late User user;
  Exception? userError;

  /// 이번 달 오늘 0시. 화면이 올해·이번 달·오늘로 시작하므로 어느 단위에서도 보인다
  final today = DateUtils.dateOnly(DateTime.now());

  setUp(() {
    repository = FakeReservationStatsRepository();
    userError = null;
  });

  void addReservation({
    String storeId = 's1',
    ReservationStatus status = ReservationStatus.confirmed,
    int totalPrice = 30000,
    int headCount = 2,
    DateTime? startTime,
  }) => repository.reservations.add(
    StatsReservation(
      storeId: storeId,
      status: status,
      customerName: '김민준',
      customerPhone: '01012345678',
      headCount: headCount,
      startTime: startTime ?? today,
      platform: ReservationPlatform.naver,
      totalPrice: totalPrice,
    ),
  );

  Future<void> pumpStats(
    WidgetTester tester, {
    Map<String, UserRole> roles = const {'s1': UserRole.admin},
    String initialLocation = '/stats',
    double textScale = 1,
    bool reduceMotion = false,
    Size size = const Size(375, 2400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    user = fakeUser.copyWith(
      storeInfos: [
        for (final MapEntry(key: id, value: role) in roles.entries)
          UserStoreInfo(
            id: id,
            name: '점포 $id',
            role: role,
            color: StoreColor.red,
            memo: '',
          ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((ref) async {
            if (userError case final error?) throw error;
            return user;
          }),
          reservationStatsUseCaseProvider.overrideWithValue(
            ReservationStatsUseCaseImpl(repository),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: GoRouter(
            initialLocation: initialLocation,
            routes: [
              tabsRoute([
                GoRoute(
                  path: SCRoute.home.path,
                  builder: (_, _) => const Scaffold(
                    body: Text('홈 화면'),
                    bottomNavigationBar: HomeTabBar(),
                  ),
                ),
                statsRoute(),
              ]),
            ],
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              reduceMotion: reduceMotion,
            ),
            child: child!,
          ),
        ),
      ),
    );
  }

  final indicator = find.byType(CircularProgressIndicator);
  final staleToast = find.textContaining('최신 통계를 불러오지 못해');

  /// 불러오기가 끝날 때까지 조회를 멈춰 둔다. 돌려준 함수를 부르면 이어서 진행한다
  void Function() holdLoading() {
    final gate = Completer<void>();
    repository.reservationsGate = gate.future;
    return () {
      repository.reservationsGate = null;
      gate.complete();
    };
  }

  /// 화면 전환이 끝날 때까지. 인디케이터가 돌고 있으면 pumpAndSettle이 끝나지 않는다
  Future<void> pumpTransition(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(of: find.byType(HomeTabBar), matching: find.text(label)),
    );
    await pumpTransition(tester);
  }

  /// 앱처럼 사용자 정보를 계속 구독한다. 통계 탭 밖에서도 계정 변경이 바로 반영된다
  ProviderContainer keepUserListened(WidgetTester tester) {
    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeTabBar)),
    );
    final subscription = container.listen(currentUserProvider, (_, _) {});
    addTearDown(subscription.close);
    return container;
  }

  /// 가장 높은 막대의 지금 높이
  double tallestBar(WidgetTester tester) => tester
      .widget<BarChart>(find.byType(BarChart))
      .data
      .barGroups
      .map((group) => group.barRods.single.toY)
      .reduce(max);

  Future<void> toggleStore(WidgetTester tester, String name) async {
    await tester.tap(find.bySemanticsLabel(RegExp('^점포 필터')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name).last);
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('점포 선택'))).pop();
    await tester.pumpAndSettle();
  }

  testWidgets('탭바의 예약 통계를 누르면 통계 화면이 열린다', (tester) async {
    addReservation();
    await pumpStats(tester, initialLocation: '/home');
    await tester.pumpAndSettle();

    await tester.tap(find.text('예약 통계'));
    await tester.pumpAndSettle();

    expect(find.text('${today.year}년 매출'), findsOneWidget);
  });

  group('역할별 표시', () {
    testWidgets('관리자는 매출과 점포별 매출을 본다', (tester) async {
      addReservation(totalPrice: 30000);
      addReservation(storeId: 's2', totalPrice: 5000);
      await pumpStats(
        tester,
        roles: {'s1': UserRole.admin, 's2': UserRole.admin},
      );
      await tester.pumpAndSettle();

      expect(find.text('${today.year}년 매출'), findsOneWidget);
      // 제목·오늘·이번 달·올해·확정
      expect(find.text('35,000원'), findsNWidgets(5));
      expect(find.text('점포별 비교'), findsOneWidget);
      expect(find.text('5,000원'), findsOneWidget);
      expect(find.textContaining('관리자인 점포'), findsNothing);
    });

    testWidgets('스태프·뷰어는 금액 대신 예약 건수와 방문자를 본다', (tester) async {
      addReservation(headCount: 3);
      addReservation(storeId: 's2', headCount: 4);
      await pumpStats(
        tester,
        roles: {'s1': UserRole.staff, 's2': UserRole.viewer},
      );
      await tester.pumpAndSettle();

      expect(find.text('${today.year}년 예약'), findsOneWidget);
      expect(find.textContaining('원'), findsNothing);
      expect(find.text('점포별 방문자'), findsOneWidget);
      expect(find.text('3명'), findsOneWidget);
      expect(find.text('4명'), findsOneWidget);
    });

    testWidgets('일부 점포만 관리자면 금액의 범위를 적고 다른 점포는 방문자만 보여준다', (tester) async {
      addReservation(totalPrice: 30000);
      addReservation(storeId: 's2', totalPrice: 5000, headCount: 4);
      await pumpStats(
        tester,
        roles: {'s1': UserRole.admin, 's2': UserRole.staff},
      );
      await tester.pumpAndSettle();

      expect(find.text('관리자인 점포 1곳의 매출'), findsOneWidget);
      expect(find.text('예약 현황 · 금액은 관리자인 점포만'), findsOneWidget);
      expect(find.text('5,000원'), findsNothing);
      expect(find.text('35,000원'), findsNothing);
      expect(find.text('방문자 4명'), findsOneWidget);
    });
  });

  group('점포별 비교', () {
    testWidgets('속한 점포가 하나면 숨긴다', (tester) async {
      addReservation();
      await pumpStats(tester);
      await tester.pumpAndSettle();

      expect(find.text('플랫폼별 예약'), findsOneWidget);
      expect(find.text('점포별 비교'), findsNothing);
    });

    testWidgets('필터로 하나만 고르면 숨기고 그 점포만 집계한다', (tester) async {
      addReservation(totalPrice: 30000);
      addReservation(storeId: 's2', totalPrice: 5000);
      await pumpStats(
        tester,
        roles: {'s1': UserRole.admin, 's2': UserRole.admin},
      );
      await tester.pumpAndSettle();
      expect(find.text('점포별 비교'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('점포 필터'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('점포 s2').last);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.text('점포 선택'))).pop();
      await tester.pumpAndSettle();

      expect(find.text('점포별 비교'), findsNothing);
      expect(find.text('35,000원'), findsNothing);
      expect(find.text('30,000원'), findsWidgets);
    });
  });

  testWidgets('보는 도중 사용자 정보가 갱신돼도 고른 점포가 유지된다', (tester) async {
    addReservation(totalPrice: 30000);
    addReservation(storeId: 's2', totalPrice: 5000);
    await pumpStats(
      tester,
      roles: {'s1': UserRole.admin, 's2': UserRole.admin},
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('점포 필터'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('점포 s2').last);
    await tester.pumpAndSettle();
    final modal = tester.element(find.text('점포 선택'));
    final container = ProviderScope.containerOf(modal);
    Navigator.of(modal).pop();
    await tester.pumpAndSettle();

    // 멤버 구성 변화 알림을 받으면 앱이 사용자 정보를 다시 불러온다
    container.invalidate(currentUserProvider);
    await tester.pumpAndSettle();

    expect(find.text('35,000원'), findsNothing);
    expect(find.text('30,000원'), findsWidgets);
  });

  testWidgets('확정 예약이 없어도 점포가 여럿이면 점포별 비교를 보여준다', (tester) async {
    addReservation(status: ReservationStatus.pending);
    await pumpStats(
      tester,
      roles: {'s1': UserRole.admin, 's2': UserRole.admin},
    );
    await tester.pumpAndSettle();

    expect(find.text('점포별 비교'), findsOneWidget);
    expect(find.text('방문자 0명'), findsNWidgets(2));
  });

  group('기간', () {
    testWidgets('단위를 바꾸면 제목과 비교 기간이 바뀌고 년은 비교하지 않는다', (tester) async {
      addReservation();
      await pumpStats(tester);
      await tester.pumpAndSettle();
      expect(find.textContaining('작년'), findsOneWidget);

      await tester.tap(find.text('일'));
      await tester.pumpAndSettle();
      expect(find.text('${today.year}년 ${today.month}월 매출'), findsOneWidget);
      expect(find.textContaining('지난달'), findsOneWidget);

      await tester.tap(find.text('년'));
      await tester.pumpAndSettle();
      expect(find.text('전체 기간 매출'), findsOneWidget);
      expect(find.textContaining('작년'), findsNothing);
      expect(find.textContaining('지난달'), findsNothing);
    });

    testWidgets('연도를 고르면 그 해를 집계하고 취소하면 그대로 둔다', (tester) async {
      addReservation(startTime: DateTime(today.year - 1, 5), totalPrice: 7000);
      await pumpStats(tester);
      await tester.pumpAndSettle();

      Future<void> pickPreviousYear(String button) async {
        await tester.tap(find.text('${today.year}년').first);
        await tester.pumpAndSettle();
        await tester.drag(
          find.text('${today.year}년').last,
          const Offset(0, 40),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();
      }

      await pickPreviousYear('취소');
      expect(find.text('${today.year}년 매출'), findsOneWidget);

      await pickPreviousYear('완료');
      expect(find.text('${today.year - 1}년 매출'), findsOneWidget);
      expect(find.text('7,000원'), findsWidgets);
    });

    testWidgets('막대를 누르면 그 막대의 값을 보여준다', (tester) async {
      addReservation(startTime: DateTime(today.year), totalPrice: 7000);
      await pumpStats(tester);
      await tester.pumpAndSettle();

      List<int> labeledBars() => [
        for (final group
            in tester.widget<BarChart>(find.byType(BarChart)).data.barGroups)
          if (group.showingTooltipIndicators.isNotEmpty) group.x,
      ];
      expect(labeledBars(), [0]);

      final chart = tester.getRect(find.byType(BarChart));
      // 12월 막대 — 값이 0이라 막대 위 빈 곳을 누른다
      await tester.tapAt(
        Offset(chart.right - chart.width / 24, chart.top + 60),
      );
      await tester.pumpAndSettle();

      expect(labeledBars(), [11]);
    });
  });

  group('상태', () {
    testWidgets('예약이 없으면 안내를 보여주고 오늘·이번 달·올해만 남긴다', (tester) async {
      await pumpStats(tester);
      await tester.pumpAndSettle();

      expect(find.text('이 기간에 예약이 없습니다'), findsOneWidget);
      expect(find.text('올해'), findsOneWidget);
      expect(find.text('예약 현황'), findsNothing);
      expect(find.textContaining('작년'), findsNothing);
    });

    testWidgets('불러오는 동안에는 숫자를 보여주지 않는다', (tester) async {
      final gate = Completer<void>();
      repository.reservationsGate = gate.future;
      addReservation();
      await pumpStats(tester);
      await tester.pump();

      expect(find.textContaining('매출'), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('${today.year}년 매출'), findsOneWidget);
    });

    testWidgets('불러오지 못하면 다시 시도할 수 있다', (tester) async {
      addReservation();
      repository.reservationsError = ReservationNetworkException(message: '');
      await pumpStats(tester);
      await tester.pumpAndSettle();
      expect(find.text('통계를 불러오지 못했습니다'), findsOneWidget);

      repository.reservationsError = null;
      await tester.tap(find.text('다시 시도'));
      await tester.pumpAndSettle();

      expect(find.text('통계를 불러오지 못했습니다'), findsNothing);
      expect(find.text('${today.year}년 매출'), findsOneWidget);
    });

    /// 토스트가 떠 있는 동안 확인한다. pumpAndSettle은 사라질 때까지 기다린다
    Future<void> pumpUntilLoaded(WidgetTester tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.pump();
      }
    }

    final offlineToast = find.textContaining('인터넷에 연결할 수 없어');

    testWidgets('오프라인이면 그래프를 보여주고 저장된 예약으로 계산했음을 토스트로 알린다', (tester) async {
      addReservation(totalPrice: 30000);
      repository.isOffline = true;
      await pumpStats(tester);
      await pumpUntilLoaded(tester);

      expect(offlineToast, findsOneWidget);
      expect(find.byType(BarChart), findsOneWidget);
      await tester.pumpAndSettle();
      expect(offlineToast, findsNothing);
      // 제목과 확정. 서버 합계인 오늘·이번 달·올해는 비운다
      expect(find.text('30,000원'), findsNWidgets(2));
      expect(find.text('-'), findsNWidgets(3));
    });

    testWidgets('오프라인에서 기간을 바꿔도 토스트를 다시 띄우지 않는다', (tester) async {
      repository.isOffline = true;
      await pumpStats(tester);
      await pumpUntilLoaded(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('일'));
      await pumpUntilLoaded(tester);

      expect(find.text('기기에 저장된 예약이 없습니다'), findsOneWidget);
      expect(offlineToast, findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('온라인이면 토스트를 띄우지 않는다', (tester) async {
      addReservation();
      await pumpStats(tester);
      await pumpUntilLoaded(tester);

      expect(find.byType(BarChart), findsOneWidget);
      expect(offlineToast, findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('오프라인에서 저장된 예약이 없으면 예약이 없다고 단정하지 않는다', (tester) async {
      repository.isOffline = true;
      await pumpStats(tester);
      await tester.pumpAndSettle();

      expect(find.text('기기에 저장된 예약이 없습니다'), findsOneWidget);
      expect(find.text('이 기간에 예약이 없습니다'), findsNothing);
    });

    testWidgets('필터에서 모두 해제하면 고른 점포가 없다고 알린다', (tester) async {
      addReservation();
      await pumpStats(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('점포 필터'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('전체 해제'));
      await tester.pumpAndSettle();

      expect(find.text('선택한 점포가 없습니다'), findsOneWidget);
    });
  });

  group('탭에 다시 들어올 때', () {
    testWidgets('이전 통계 위에 로딩 표시를 띄우고 받으면 바꾼다', (tester) async {
      addReservation(totalPrice: 30000);
      await pumpStats(tester);
      await tester.pumpAndSettle();
      await openTab(tester, '홈');

      addReservation(totalPrice: 5000);
      final resume = holdLoading();
      await openTab(tester, '예약 통계');

      expect(find.text('30,000원'), findsWidgets);
      expect(indicator, findsOneWidget);

      resume();
      await tester.pumpAndSettle();
      expect(find.text('35,000원'), findsWidgets);
      expect(find.text('30,000원'), findsNothing);
      expect(indicator, findsNothing);
    });

    testWidgets('고른 기간과 뺀 점포가 그대로다', (tester) async {
      addReservation(totalPrice: 30000);
      addReservation(storeId: 's2', totalPrice: 5000);
      await pumpStats(
        tester,
        roles: {'s1': UserRole.admin, 's2': UserRole.admin},
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('일'));
      await tester.pumpAndSettle();
      await toggleStore(tester, '점포 s2');

      await openTab(tester, '홈');
      await openTab(tester, '예약 통계');
      await tester.pumpAndSettle();

      expect(find.text('${today.year}년 ${today.month}월 매출'), findsOneWidget);
      expect(find.text('30,000원'), findsWidgets);
      expect(find.text('35,000원'), findsNothing);
    });

    testWidgets('새로 불러오지 못하면 이전 통계를 그대로 두고 토스트로 알린다', (tester) async {
      addReservation(totalPrice: 30000);
      await pumpStats(tester);
      await tester.pumpAndSettle();
      await openTab(tester, '홈');

      repository.reservationsError = ReservationNetworkException(message: '');
      await openTab(tester, '예약 통계');

      expect(staleToast, findsOneWidget);
      await tester.pumpAndSettle();
      expect(staleToast, findsNothing);
      expect(find.text('30,000원'), findsWidgets);
      expect(find.text('통계를 불러오지 못했습니다'), findsNothing);

      // 다시 들어와 또 실패하면 또 알린다
      await openTab(tester, '홈');
      expect(staleToast, findsNothing);
      await openTab(tester, '예약 통계');
      expect(staleToast, findsOneWidget);
      expect(find.text('30,000원'), findsWidgets);
      await tester.pumpAndSettle();
    });

    testWidgets('계정이 바뀌었으면 이전 계정의 통계와 필터를 쓰지 않는다', (tester) async {
      addReservation(totalPrice: 30000);
      addReservation(storeId: 's2', totalPrice: 5000);
      await pumpStats(
        tester,
        roles: {'s1': UserRole.admin, 's2': UserRole.admin},
      );
      await tester.pumpAndSettle();
      final container = keepUserListened(tester);
      await toggleStore(tester, '점포 s2');
      await openTab(tester, '홈');

      user = user.copyWith(id: 'other-user');
      container.invalidate(currentUserProvider);
      await tester.pumpAndSettle();
      final resume = holdLoading();
      await openTab(tester, '예약 통계');

      expect(find.textContaining('원'), findsNothing);
      expect(indicator, findsOneWidget);

      resume();
      await tester.pumpAndSettle();
      expect(find.text('35,000원'), findsWidgets);
    });

    testWidgets('떠나 있는 동안에는 조회하지 않고 들어오면 한 번만 조회한다', (tester) async {
      addReservation();
      await pumpStats(tester);
      await tester.pumpAndSettle();
      final container = keepUserListened(tester);
      await openTab(tester, '홈');
      expect(repository.reservationsQueryCount, 1);

      container.invalidate(currentUserProvider);
      await tester.pumpAndSettle();
      expect(repository.reservationsQueryCount, 1);

      await openTab(tester, '예약 통계');
      await tester.pumpAndSettle();
      expect(repository.reservationsQueryCount, 2);
    });

    testWidgets('사용자 정보를 다시 읽지 못해도 기다리지 않고 통계를 불러온다', (tester) async {
      addReservation();
      await pumpStats(tester, initialLocation: '/home');
      await tester.pumpAndSettle();
      final container = keepUserListened(tester);
      await tester.pumpAndSettle();
      userError = UserNetworkException(message: '오프라인');
      container.invalidate(currentUserProvider);
      await pumpTransition(tester);

      await openTab(tester, '예약 통계');
      await pumpTransition(tester);

      expect(indicator, findsNothing);
      expect(find.textContaining('원'), findsWidgets);
    });

    testWidgets('여전히 오프라인이면 토스트로 다시 알린다', (tester) async {
      repository.isOffline = true;
      await pumpStats(tester);
      await tester.pumpAndSettle();
      await openTab(tester, '홈');
      expect(find.textContaining('인터넷에 연결할 수 없어'), findsNothing);

      await openTab(tester, '예약 통계');

      expect(find.textContaining('인터넷에 연결할 수 없어'), findsOneWidget);
      await tester.pumpAndSettle();
    });
  });

  group('조건을 바꿔 불러오는 동안', () {
    testWidgets('이전 통계를 그 기간의 제목과 함께 보여준다', (tester) async {
      addReservation(totalPrice: 30000);
      await pumpStats(tester);
      await tester.pumpAndSettle();

      final resume = holdLoading();
      await tester.tap(find.text('년'));
      await pumpTransition(tester);

      expect(find.text('${today.year}년 매출'), findsOneWidget);
      expect(find.text('30,000원'), findsWidgets);
      expect(indicator, findsOneWidget);

      resume();
      await tester.pumpAndSettle();
      expect(find.text('전체 기간 매출'), findsOneWidget);
      expect(indicator, findsNothing);
    });

    testWidgets('불러오지 못하면 다른 기간의 숫자를 남기지 않고 알린다', (tester) async {
      addReservation(totalPrice: 30000);
      await pumpStats(tester);
      await tester.pumpAndSettle();

      repository.reservationsError = ReservationNetworkException(message: '');
      await tester.tap(find.text('일'));
      await pumpTransition(tester);

      expect(staleToast, findsNothing);
      expect(find.text('통계를 불러오지 못했습니다'), findsOneWidget);
      expect(find.textContaining('30,000원'), findsNothing);
    });
  });

  testWidgets('뺀 점포가 있으면 필터 아이콘이 그 사실을 알린다', (tester) async {
    addReservation();
    await pumpStats(
      tester,
      roles: {'s1': UserRole.admin, 's2': UserRole.admin},
    );
    await tester.pumpAndSettle();
    final filtered = find.bySemanticsLabel('점포 필터, 뺀 점포 있음');
    expect(filtered, findsNothing);

    await toggleStore(tester, '점포 s2');
    expect(filtered, findsOneWidget);

    await toggleStore(tester, '점포 s2');
    expect(filtered, findsNothing);
  });

  group('움직임', () {
    /// 불러오기가 끝나 통계가 나타난 첫 프레임까지
    Future<void> pumpUntilShown(WidgetTester tester) async {
      while (indicator.evaluate().isNotEmpty ||
          find.byType(BarChart).evaluate().isEmpty) {
        await tester.pump();
      }
    }

    testWidgets('처음 들어오면 막대가 0에서 자라고 글자는 바로 최종 값이다', (tester) async {
      addReservation(totalPrice: 30000);
      await pumpStats(tester);
      await pumpUntilShown(tester);

      expect(tallestBar(tester), 0);
      expect(find.text('30,000원'), findsWidgets);
      await tester.pump(const Duration(milliseconds: 100));
      final growing = tallestBar(tester);
      expect(growing, inExclusiveRange(0, 1));

      await tester.pumpAndSettle();
      expect(tallestBar(tester), 1);
    });

    testWidgets('다시 들어와 바뀐 값이 없으면 움직이지 않는다', (tester) async {
      addReservation();
      await pumpStats(tester);
      await tester.pumpAndSettle();
      await openTab(tester, '홈');

      final resume = holdLoading();
      await tester.tap(find.text('예약 통계'));
      // 기다리면 0에서 다시 자랐더라도 이미 끝나 있다. 나타난 첫 프레임을 본다
      while (find.byType(BarChart).evaluate().isEmpty) {
        await tester.pump();
      }
      expect(tallestBar(tester), 1);
      await pumpTransition(tester);

      resume();
      await pumpUntilShown(tester);
      expect(tallestBar(tester), 1);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('단위를 바꾸면 막대가 0에서 새로 자란다', (tester) async {
      addReservation();
      await pumpStats(tester);
      await tester.pumpAndSettle();

      final resume = holdLoading();
      await tester.tap(find.text('년'));
      await pumpTransition(tester);
      expect(tallestBar(tester), 1);

      resume();
      await pumpUntilShown(tester);
      expect(tallestBar(tester), 0);
      await tester.pumpAndSettle();
      expect(tallestBar(tester), 1);
    });

    testWidgets('동작 줄이기를 켰으면 움직이지 않고 바로 바꾼다', (tester) async {
      addReservation();
      await pumpStats(tester, reduceMotion: true);
      await pumpUntilShown(tester);

      expect(tallestBar(tester), 1);
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  testWidgets('한 플랫폼에만 예약이 있어도 100%가 줄바꿈되지 않는다', (tester) async {
    addReservation();
    await pumpStats(tester);
    await tester.pumpAndSettle();

    final ratio = tester.renderObject<RenderParagraph>(find.text('100%'));
    expect(
      ratio.size.width,
      greaterThanOrEqualTo(ratio.getMaxIntrinsicWidth(double.infinity)),
    );
  });

  for (final width in [320.0, 375.0]) {
    testWidgets('폭 $width에서 배율 1.3배와 100억대 금액에도 넘치지 않는다', (tester) async {
      addReservation(totalPrice: 12345678901, headCount: 12345);
      addReservation(storeId: 's2', totalPrice: 12345678901);
      await pumpStats(
        tester,
        roles: {'s1': UserRole.admin, 's2': UserRole.admin},
        textScale: maxTextScaleFactor,
        size: Size(width, 2800),
      );
      await tester.pumpAndSettle();

      // 넘치면 RenderFlex overflow 예외로 실패한다. 오늘·이번 달·올해는 칸 폭도 확인한다
      expect(tester.takeException(), isNull);
      final cellWidth = (width - horizontalPadding * 2) / 3;
      for (final title in ['오늘', '이번 달', '올해']) {
        final cell = find.ancestor(
          of: find.text(title),
          matching: find.byType(Column),
        );
        final amount = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: cell.first,
            matching: find.text('24,691,357,802원'),
          ),
        );
        // 칸을 넘으면 예외 없이 잘리므로, 잘리지 않았을 때의 폭을 잰다
        expect(
          amount.getMaxIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(cellWidth),
        );
      }
    });
  }
}
