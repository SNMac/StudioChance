import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:studio_chance/common/enums/weekday.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/domain/entities/day_group.dart';
import 'package:studio_chance/domain/entities/headcount_rule.dart';
import 'package:studio_chance/domain/entities/price_setting.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/entities/time_slot.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_update_controller.dart';
import 'package:studio_chance/presentation/commons/store_input/screens/price_time_input_screen.dart';
import 'package:studio_chance/presentation/commons/store_input/widgets/time_slot_input_form.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

import '../../../helpers/fake_entities.dart';
import '../../../helpers/mocks.dart';

TimeSlot _slot(int startTime, int endTime, int price) => TimeSlot.empty()
    .copyWith(startTime: startTime, endTime: endTime, price: price);

Store _storeWith(List<TimeSlot> timeSlots) => fakeStore.copyWith(
  spaceOptions: [
    SpaceOption(
      id: 'space-1',
      name: '기본 공간',
      priceSetting: PriceSetting(
        dayGroups: [
          DayGroup(
            days: [Weekday.monday],
            headcountRule: const HeadcountRule(
              headcountBase: 4,
              headcountExtraPrice: 2000,
              isHeadcountHourly: true,
              isHeadcountPerPerson: true,
            ),
            timeSlots: timeSlots,
          ),
        ],
      ),
    ),
  ],
);

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [
        storeUseCaseProvider.overrideWith((ref) => MockStoreUseCase()),
        currentUserProvider.overrideWith((ref) async => fakeUser),
      ],
    );
  });

  tearDown(() => container.dispose());

  /// 실제 앱처럼 점포 수정 화면 위에 기준 시간 화면을 push한다
  Future<void> openScreen(WidgetTester tester, Store store) async {
    // 시간대가 여러 개여도 스크롤 없이 누를 수 있는 높이
    tester.view.physicalSize = const Size(500, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // 점포 수정 화면이 열려 있는 동안처럼 폼 상태를 유지한다
    container.listen(storeUpdateControllerProvider(store), (_, _) {});
    final router = GoRouter(
      initialLocation: '/host',
      routes: [
        GoRoute(
          path: '/host',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () => context.push(
                '/price-time',
                extra: <String, dynamic>{
                  'store': store,
                  'spaceIndex': 0,
                  'groupIndex': 0,
                },
              ),
              child: const Text('입력 열기'),
            ),
          ),
        ),
        GoRoute(
          path: '/price-time',
          builder: (context, state) => const PriceTimeInputScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.tap(find.text('입력 열기'));
    await tester.pumpAndSettle();
  }

  List<TimeSlot> savedSlots(Store store) => container
      .read(storeUpdateControllerProvider(store))
      .spaceOptions
      .first
      .priceSetting
      .dayGroups
      .first
      .timeSlots;

  /// [index]번째 시간대 입력 폼 안의 [matching]
  Finder inForm(int index, Finder matching) => find.descendant(
    of: find.byType(TimeSlotInputForm).at(index),
    matching: matching,
  );

  String priceTextAt(WidgetTester tester, int index) => tester
      .widget<TextField>(inForm(index, find.byType(TextField)))
      .controller!
      .text;

  Future<void> deleteAt(WidgetTester tester, int index) async {
    await tester.tap(inForm(index, find.text('삭제')));
    await tester.pumpAndSettle();
    // 확인 창의 버튼만 TextButton이다
    await tester.tap(find.widgetWithText(TextButton, '삭제'));
    await tester.pumpAndSettle();
  }

  bool canSave(WidgetTester tester) =>
      tester.widget<TextButton>(find.widgetWithText(TextButton, '완료')).enabled;

  testWidgets('중간 시간대를 지워도 남은 시간대는 자기 요금을 보여 주고, 포커스를 줘도 요금이 바뀌지 않는다', (
    tester,
  ) async {
    final store = _storeWith([
      _slot(0, 360, 1000),
      _slot(360, 720, 2000),
      _slot(720, 1080, 3000),
    ]);
    await openScreen(tester, store);

    await deleteAt(tester, 1);
    expect(priceTextAt(tester, 0), '1,000원');
    expect(priceTextAt(tester, 1), '3,000원');

    await tester.tap(inForm(1, find.byType(TextField)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();

    expect(savedSlots(store), [_slot(0, 360, 1000), _slot(720, 1080, 3000)]);
  });

  testWidgets('시간대를 복사하면 복사한 요금이 바로 아래에 들어가고 그 뒤 시간대의 요금은 그대로다', (
    tester,
  ) async {
    await openScreen(
      tester,
      _storeWith([_slot(0, 360, 1000), _slot(360, 720, 2000)]),
    );

    await tester.tap(inForm(0, find.text('복사')));
    await tester.pumpAndSettle();

    expect(
      [for (var i = 0; i < 3; i++) priceTextAt(tester, i)],
      ['1,000원', '1,000원', '2,000원'],
    );
  });

  testWidgets('하나뿐인 시간대를 지우면 요금 입력란이 비고, 요금을 입력할 때까지 완료를 누를 수 없다', (
    tester,
  ) async {
    await openScreen(tester, _storeWith([_slot(0, 360, 1000)]));
    expect(canSave(tester), isTrue);

    await deleteAt(tester, 0);
    expect(priceTextAt(tester, 0), isEmpty);
    expect(canSave(tester), isFalse);

    await tester.enterText(inForm(0, find.byType(TextField)), '5000');
    await tester.pump();
    expect(canSave(tester), isTrue);
  });

  testWidgets('시작 시간을 23시 30분으로 고르면 끝 시간은 하루의 끝이 된다', (tester) async {
    final store = _storeWith([_slot(600, 660, 1000)]);
    await openScreen(tester, store);

    await tester.tap(find.text('기준 시작 시간'));
    await tester.pumpAndSettle();
    tester
        .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
        .onDateTimeChanged(DateTime(2027, 1, 1, 23, 30));
    await tester.pump();
    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();

    expect(savedSlots(store), [_slot(1410, minutesPerDay, 1000)]);
  });

  testWidgets('시작이 끝보다 늦게 저장된 시간대가 있으면 어느 시간대인지 알리고 저장하지 않는다', (tester) async {
    final store = _storeWith([_slot(600, 660, 1000), _slot(1410, 30, 2000)]);
    await openScreen(tester, store);

    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();

    expect(find.text('기준 시간 오류'), findsOneWidget);
    expect(find.byType(PriceTimeInputScreen), findsOneWidget);
  });

  testWidgets('저장된 끝 시간 0은 하루의 끝으로 보고 겹침을 검사한다', (tester) async {
    await openScreen(
      tester,
      _storeWith([_slot(600, 0, 1000), _slot(1200, 1260, 2000)]),
    );

    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();

    expect(find.text('기준 시간 중복'), findsOneWidget);
  });

  testWidgets('화면 안에서 시간대를 추가해 23개가 되면 더 추가하거나 복사할 수 없다', (tester) async {
    await openScreen(
      tester,
      _storeWith([for (var i = 0; i < 22; i++) _slot(i * 60, i * 60 + 60, 0)]),
    );

    await tester.ensureVisible(inForm(0, find.text('추가')));
    await tester.tap(inForm(0, find.text('추가')));
    await tester.pumpAndSettle();

    expect(find.byType(TimeSlotInputForm), findsNWidgets(23));
    expect(find.text('추가'), findsNothing);
    expect(find.text('복사'), findsNothing);
  });
}
