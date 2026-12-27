import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/domain/entities/reservation_stats.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_customer_card.dart';
import 'package:studio_chance/presentation/stats/widgets/stats_motion.dart';

void main() {
  const minjun = CustomerVisits(name: '김민준', phone: '01011112222', count: 5);
  const seoyeon = CustomerVisits(name: '이서연', phone: '01033334444', count: 3);
  const jiho = CustomerVisits(name: '박지호', phone: '01055556666', count: 2);

  const empty = ReservationTally(count: 0, amount: 0);

  Future<void> pumpCard(WidgetTester tester, List<CustomerVisits> customers) =>
      tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => StatsMotion(
              context: context,
              animatesEntrance: true,
              child: StatsCustomerCard(
                stats: ReservationStats(
                  confirmed: empty,
                  pending: empty,
                  canceled: empty,
                  previousConfirmed: null,
                  bars: const [],
                  platformCounts: const {},
                  topCustomers: customers,
                  stores: const [],
                  today: null,
                  thisMonth: null,
                  thisYear: null,
                  isFromCache: false,
                ),
              ),
            ),
          ),
        ),
      );

  testWidgets('처음 나타날 때와 같은 고객의 횟수가 바뀔 때 움직인다', (tester) async {
    await pumpCard(tester, [minjun, seoyeon]);
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();

    await pumpCard(tester, [minjun.copyWith(count: 6), seoyeon]);
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(find.text('6회'), findsOneWidget);
  });

  testWidgets('다른 고객으로 바뀌거나 순위만 바뀌면 움직이지 않는다', (tester) async {
    await pumpCard(tester, [minjun, seoyeon]);
    await tester.pumpAndSettle();

    await pumpCard(tester, [minjun, jiho]);
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.text('2회'), findsOneWidget);

    await pumpCard(tester, [jiho, minjun]);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
