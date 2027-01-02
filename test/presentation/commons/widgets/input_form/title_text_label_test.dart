import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:studio_chance/presentation/commons/widgets/input_form/title_text_label.dart';

import '../../../../helpers/max_text_scale_wrapper.dart';

void main() {
  group('TitleTextLabel 큰 글자 배율', () {
    for (final width in maxTextScaleTestScreenWidths) {
      testWidgets(
        'scaleDownToFit이면 ${width.toInt()}pt에서 일시가 잘리지 않고 행 안에 들어간다',
        (tester) async {
          await tester.pumpWidget(
            wrapAtMaxTextScale(
              const TitleTextLabel(
                title: '입실 일시',
                content: longestDateTimeText,
                scaleDownToFit: true,
              ),
              screenWidth: width,
            ),
          );

          expect(tester.takeException(), isNull);
          final paragraph = tester.renderObject<RenderParagraph>(
            find.text(longestDateTimeText),
          );
          expect(paragraph.didExceedMaxLines, isFalse);
          expect(
            tester.getRect(find.text(longestDateTimeText)).right,
            lessThanOrEqualTo(
              tester.getRect(find.byType(TitleTextLabel)).right,
            ),
          );
        },
      );

      testWidgets('기본값이면 ${width.toInt()}pt에서 긴 점포명이 한 줄로 말줄임되어 행 안에 들어간다', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrapAtMaxTextScale(
            // 예약 상세의 예약 점포 행처럼 점포 색상 점을 앞에 붙인다
            const TitleTextLabel(
              title: '예약 점포',
              content: longStoreName,
              leading: SizedBox(width: 8, height: 8),
            ),
            screenWidth: width,
          ),
        );

        expect(tester.takeException(), isNull);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(longStoreName),
        );
        expect(paragraph.didExceedMaxLines, isTrue);
        expect(
          tester.getRect(find.text(longStoreName)).right,
          lessThanOrEqualTo(tester.getRect(find.byType(TitleTextLabel)).right),
        );
      });
    }
  });
}
