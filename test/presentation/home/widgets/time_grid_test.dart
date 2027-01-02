import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:studio_chance/presentation/home/utils/calendar_events_utils.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/reservation_cell.dart';
import 'package:studio_chance/presentation/home/widgets/three_day_calendar/time_grid.dart';

import '../../../helpers/fake_entities.dart';

/// 미국 동부의 서머타임 전환일로 하루가 23·25시간이다. 한국에는 서머타임이 없어 늘 통과하므로
/// `TZ=America/New_York fvm flutter test <이 파일>`로 확인한다
void main() {
  /// [date]의 [startHour]시부터 [endHour]시까지인 예약의 블록이 그날 열에서 차지하는 영역.
  /// 음수면 전날, 24를 넘으면 다음 날의 시각이다
  Future<Rect> blockRect(
    WidgetTester tester,
    DateTime date, {
    required int startHour,
    required int endHour,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final (events, reservations, _) = buildEventsFromReservations([
      fakeReservation.copyWith(
        startTime: DateTime(date.year, date.month, date.day, startHour),
        endTime: DateTime(date.year, date.month, date.day, endHour),
      ),
    ]);
    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: TimeGrid(
            scrollController: scrollController,
            isToday: false,
            events: eventsForDate(events, date, allDay: false),
            reservations: reservations,
            onOpenDetailModal: (_) async {},
            isInteractionBlocked: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return tester.getRect(find.byType(ReservationCell));
  }

  final ordinaryDay = DateTime(2027, 6, 16);
  for (final (dayName, date) in [
    ('서머타임이 시작하는 날', DateTime(2027, 3, 14)),
    ('서머타임이 끝나는 날', DateTime(2027, 11, 7)),
  ]) {
    for (final (name, startHour, endHour) in [
      ('전환 시각을 걸친', 0, 4),
      ('자정에 끝나는', 0, 24),
      ('다음 날로 넘어가는', 1, 30),
      ('전날에서 이어지는', -2, 4),
      ('전날에서 이어져 다음 날로 넘어가는', -2, 34),
    ]) {
      testWidgets('$dayName에도 $name 예약의 블록은 평소와 같은 시각에 걸친다', (tester) async {
        final expected = await blockRect(
          tester,
          ordinaryDay,
          startHour: startHour,
          endHour: endHour,
        );
        expect(
          await blockRect(tester, date, startHour: startHour, endHour: endHour),
          expected,
        );
      });
    }
  }

  for (final endHour in [25, 34, 58]) {
    testWidgets('사흘 이상 걸친 예약의 가운데 날 블록은 위아래 모두 이어지는 모양이다 (끝: $endHour시)', (
      tester,
    ) async {
      final fromPreviousDay = await blockRect(
        tester,
        ordinaryDay,
        startHour: -2,
        endHour: 4,
      );
      final toNextDay = await blockRect(
        tester,
        ordinaryDay,
        startHour: 1,
        endHour: 30,
      );
      final middleDay = await blockRect(
        tester,
        ordinaryDay,
        startHour: -2,
        endHour: endHour,
      );
      expect(middleDay.top, fromPreviousDay.top);
      expect(middleDay.bottom, toNextDay.bottom);
    });
  }
}
