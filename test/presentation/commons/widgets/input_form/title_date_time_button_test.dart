import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/title_date_time_button.dart';

import '../../../../helpers/max_text_scale_wrapper.dart';

/// `formattedDateTime`이 만드는 가장 긴 형태 (두 자리 월·일, 요일, 시각).
const _dateTime = '2026. 11. 01. (일) 22:00';

void main() {
  group('TitleDateTimeButton', () {
    testWidgets('mode이 dateAndTime에서 date로 바뀌어도 예외가 발생하지 않는다', (tester) async {
      var mode = CupertinoDatePickerMode.dateAndTime;
      late StateSetter setParentState;

      await tester.pumpWidget(
        CupertinoApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              setParentState = setState;
              return TitleDateTimeButton(
                title: '입실 일시',
                content: '2026. 07. 30. (목) 10:00',
                isOpen: false,
                onPressed: () {},
                mode: mode,
                initialDateTime: DateTime(2026, 7, 30, 10),
                onDateTimeChanged: (_) {},
              );
            },
          ),
        ),
      );

      setParentState(() => mode = CupertinoDatePickerMode.date);
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    for (final width in maxTextScaleTestScreenWidths) {
      testWidgets('큰 글자 배율이어도 ${width.toInt()}pt에서 일시가 한 줄로 행 안에 들어간다', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrapAtMaxTextScale(
            TitleDateTimeButton(
              title: '입실 일시',
              content: _dateTime,
              isOpen: false,
              onPressed: () {},
              mode: CupertinoDatePickerMode.dateAndTime,
              initialDateTime: DateTime(2026, 11, 1, 22),
              onDateTimeChanged: (_) {},
            ),
            screenWidth: width,
          ),
        );

        expect(tester.takeException(), isNull);
        // 줄 수 제한이 없어 폭이 모자라면 말줄임 대신 줄바꿈된다. 글이 놓인 줄의 위치가 하나인지 본다
        final lineTops = tester
            .renderObject<RenderParagraph>(find.text(_dateTime))
            .getBoxesForSelection(
              const TextSelection(
                baseOffset: 0,
                extentOffset: _dateTime.length,
              ),
            )
            .map((box) => box.top)
            .toSet();
        expect(lineTops, hasLength(1));
        expect(
          tester.getRect(find.text(_dateTime)).right,
          lessThanOrEqualTo(
            tester.getRect(find.byType(TitleDateTimeButton)).right,
          ),
        );
      });
    }

    group('날짜 휠 생성 (#120)', () {
      late StateSetter setParentState;
      late bool isOpen;
      late DateTime initialDateTime;

      Future<void> pumpButton(WidgetTester tester) async {
        isOpen = false;
        initialDateTime = DateTime(2026, 7, 30, 10);
        await tester.pumpWidget(
          CupertinoApp(
            home: StatefulBuilder(
              builder: (context, setState) {
                setParentState = setState;
                return TitleDateTimeButton(
                  title: '입실 일시',
                  content: _dateTime,
                  isOpen: isOpen,
                  onPressed: () {},
                  mode: CupertinoDatePickerMode.dateAndTime,
                  initialDateTime: initialDateTime,
                  onDateTimeChanged: (_) {},
                );
              },
            ),
          ),
        );
      }

      final picker = find.byType(CupertinoDatePicker);

      testWidgets('닫혀 있으면 휠을 만들지 않고 펼칠 때 만든다', (tester) async {
        await pumpButton(tester);
        expect(picker, findsNothing);

        setParentState(() => isOpen = true);
        await tester.pump();
        expect(picker, findsOneWidget);

        await tester.pumpAndSettle();
        expect(picker, findsOneWidget);
      });

      testWidgets('접는 동안에는 휠이 남아 있다가 다 접히면 없어진다', (tester) async {
        await pumpButton(tester);
        setParentState(() => isOpen = true);
        await tester.pumpAndSettle();

        setParentState(() => isOpen = false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(picker, findsOneWidget);

        await tester.pumpAndSettle();
        expect(picker, findsNothing);
      });

      testWidgets('접는 도중에 다시 펼쳐도 휠이 남아 있다', (tester) async {
        await pumpButton(tester);
        setParentState(() => isOpen = true);
        await tester.pumpAndSettle();

        setParentState(() => isOpen = false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        setParentState(() => isOpen = true);
        await tester.pumpAndSettle();

        expect(picker, findsOneWidget);
      });

      testWidgets('닫혀 있는 동안 바뀐 값으로 휠이 열린다 (#60)', (tester) async {
        await pumpButton(tester);
        setParentState(() => isOpen = true);
        await tester.pumpAndSettle();
        setParentState(() => isOpen = false);
        await tester.pumpAndSettle();

        final changed = DateTime(2026, 8, 2, 15);
        setParentState(() => initialDateTime = changed);
        await tester.pump();
        setParentState(() => isOpen = true);
        await tester.pumpAndSettle();

        expect(
          tester.widget<CupertinoDatePicker>(picker).initialDateTime,
          changed,
        );
      });
    });
  });
}
