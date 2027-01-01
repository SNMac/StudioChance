import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoButton;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:studio_chance/presentation/home/widgets/monthly_calendar/monthly_calendar_grid.dart';
import 'package:studio_chance/presentation/providers/home_calendar_controller.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pumpGrid(WidgetTester tester, DateTime month) =>
      tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: MonthlyCalendarGrid(
                displayedMonth: month,
                reservationDots: const {},
              ),
            ),
          ),
        ),
      );

  List<int> range(int first, int last) => [
    for (var day = first; day <= last; day++) day,
  ];

  for (final (name, month, previous, days, next) in [
    ('1월', DateTime(2026), range(28, 31), 31, range(1, 7)),
    ('12월', DateTime(2026, 12), range(29, 30), 31, range(1, 9)),
    ('윤년 2월', DateTime(2024, 2), range(28, 31), 29, range(1, 9)),
    ('1일이 일요일인 달', DateTime(2026, 2), <int>[], 28, range(1, 14)),
    ('1일이 토요일인 달', DateTime(2026, 8), range(26, 31), 31, range(1, 5)),
  ]) {
    testWidgets('$name은 앞뒤 달의 날짜로 42칸을 채운다', (tester) async {
      await pumpGrid(tester, month);

      final shown = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(MonthlyCalendarGrid),
              matching: find.byType(Text),
            ),
          )
          .map((text) => int.parse(text.data!));
      expect(shown, [...previous, ...range(1, days), ...next]);
    });
  }

  for (final (name, month, cell, date) in [
    ('1월 첫 칸은 전년 12월', DateTime(2026), 0, DateTime(2025, 12, 28)),
    ('12월 마지막 칸은 다음 해 1월', DateTime(2026, 12), 41, DateTime(2027, 1, 9)),
    ('윤년 2월 29일', DateTime(2024, 2), 32, DateTime(2024, 2, 29)),
  ]) {
    testWidgets('$name 날짜로 이동한다', (tester) async {
      await pumpGrid(tester, month);
      await tester.tap(find.byType(CupertinoButton).at(cell));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(MonthlyCalendarGrid)),
      );
      expect(
        container.read(homeCalendarControllerProvider).selectedStartDate,
        date,
      );
    });
  }
}
