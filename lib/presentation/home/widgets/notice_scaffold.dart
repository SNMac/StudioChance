import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'package:studio_chance/presentation/commons/extensions/context_icons.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/custom_app_bar.dart';
import 'package:studio_chance/presentation/commons/widgets/app_toast.dart';

/// 고객에게 보낼 안내문을 보여 주고 공유·복사하게 하는 화면 틀 (입금·확정 안내문)
class NoticeScaffold extends StatelessWidget {
  const NoticeScaffold({
    super.key,
    required this.title,
    required this.text,
    this.loadFailure,
  });

  final String title;

  /// null이면 불러오는 중으로 표시한다
  final String? text;

  /// 점포를 불러오지 못했을 때의 안내. 있으면 안내문 대신 보여주고 공유·복사 버튼을 두지 않는다.
  /// 계좌나 장소가 빠진 안내문을 고객에게 보내지 않게 한다
  final Widget? loadFailure;

  @override
  Widget build(BuildContext context) {
    final text = this.text;
    final loadFailure = this.loadFailure;
    if (text == null || loadFailure != null) {
      return Scaffold(
        appBar: CustomAppBar(title: title),
        body: Center(
          child: loadFailure ?? const CircularProgressIndicator.adaptive(),
        ),
      );
    }

    final accentColor = Theme.of(context).colorScheme.primary;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      appBar: CustomAppBar(
        title: title,
        actions: [
          IconButton(
            icon: Icon(context.shareIcon, color: accentColor),
            onPressed: () => SharePlus.instance.share(ShareParams(text: text)),
          ),
          IconButton(
            icon: Icon(CupertinoIcons.doc_on_doc, color: accentColor),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: text));
              showAppToast(context, '복사했습니다');
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 32, 16, 32 + bottomInset),
        child: SelectableText(
          text,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(fontWeight: FontWeight.normal),
        ),
      ),
    );
  }
}
