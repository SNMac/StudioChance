import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/consent_notice/consent_notice.dart';
import 'package:studio_chance/presentation/commons/consent_notice/consent_notice_body.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/custom_app_bar.dart';

/// 동의 안내문을 읽는 화면. 가입 동의 화면과 개인정보 설정에서 연다
class ConsentNoticeScreen extends StatelessWidget {
  const ConsentNoticeScreen({super.key, required this.notice});

  final ConsentNotice notice;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.systemBackground,
      appBar: CustomAppBar(title: notice.title),
      body: ConsentNoticeBody(notice: notice),
    );
  }
}
