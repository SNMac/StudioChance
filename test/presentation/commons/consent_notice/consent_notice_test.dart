import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:studio_chance/presentation/commons/consent_notice/consent_notice.dart';
import 'package:studio_chance/presentation/commons/consent_notice/consent_notice_screen.dart';

import '../../../helpers/url_launcher_stub.dart';

void main() {
  final policyHtml = File('public/privacy.html').readAsStringSync();
  final policyText = policyHtml
      .replaceAll(RegExp('<[^>]+>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ');

  ConsentNoticeItem itemOf(ConsentNotice notice, String title) =>
      notice.items.singleWhere((item) => item.title == title);

  // 한쪽만 고치면 사용자가 동의한 내용과 공개한 내용이 달라진다
  for (final (notice, itemsTitle, retentions) in [
    (
      usageDataNotice,
      '수집하는 항목',
      [
        '앱을 마지막으로 쓴 날부터 최대 14개월',
        '그 전에 동의를 철회하거나 계정을 삭제하면 지체 없이 Google에 삭제를 요청합니다',
      ],
    ),
    (screenshotNotice, '보내는 항목', ['최대 24시간', '악용이 의심되면 최대 90일']),
  ]) {
    test('${notice.title}: 항목, 보관 기간, 받는 곳, 국가가 개인정보 처리방침과 같다', () {
      final recipient = itemOf(notice, '받는 곳');
      final retention = itemOf(notice, '보관 기간').body;
      for (final phrase in retentions) {
        expect(retention, contains(phrase));
      }

      for (final phrase in [
        ...itemOf(notice, itemsTitle).body.split(', '),
        ...retentions,
        ...recipient.body.replaceAll('와 그 계열사', '').split('\n'),
        itemOf(notice, '이전하는 국가').body,
      ]) {
        expect(policyText, contains(phrase));
      }
      expect(policyHtml, contains(recipient.contact!.url));
    });
  }

  Future<void> openNotice(WidgetTester tester, ConsentNotice notice) async {
    await tester.pumpWidget(
      MaterialApp(home: ConsentNoticeScreen(notice: notice)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('연락처를 누르면 메일 앱이나 페이지를 연다', (tester) async {
    final opened = stubUrlLauncher(tester);

    await openNotice(tester, usageDataNotice);
    await tester.tap(find.textContaining('googlekrsupport@google.com'));
    await openNotice(tester, screenshotNotice);
    await tester.tap(
      find.textContaining('support.google.com/cloud/contact/dpo'),
    );

    expect(opened, [
      'mailto:googlekrsupport@google.com',
      'https://support.google.com/cloud/contact/dpo',
    ]);
  });

  testWidgets('글을 길게 눌러 골라 복사할 수 있다', (tester) async {
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await openNotice(tester, usageDataNotice);

    final contact = find.textContaining('googlekrsupport@google.com');
    await tester.longPressAt(tester.getTopLeft(contact) + const Offset(20, 8));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();

    expect(copied, contains('연락처: googlekrsupport@google.com'));
    expect(copied, contains(itemOf(usageDataNotice, '목적').body));
  });
}
