import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/presentation/commons/consent_notice/consent_notice.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/open_link.dart';
import 'package:studio_chance/presentation/commons/widgets/safe_area_with_padding.dart';

/// 안내문의 항목들. 글을 드래그해 복사할 수 있다
///
/// 복사한 글에 보이지 않는 문자가 섞이지 않도록 `AppText`를 쓰지 않는다 (docs/ui-patterns.md)
class ConsentNoticeBody extends StatelessWidget {
  const ConsentNoticeBody({super.key, required this.notice, this.headline});

  final ConsentNotice notice;

  /// 항목 위에 크게 쓰는 질문
  final String? headline;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bodyStyle = textTheme.labelLarge?.copyWith(
      color: context.secondaryLabel,
    );

    return SelectionArea(
      child: SingleChildScrollView(
        child: SafeAreaWithPadding(
          padding: const EdgeInsetsDirectional.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              if (headline case final headline?)
                Text(headline, style: textTheme.titleLarge),
              for (final item in notice.items)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 2,
                  children: [
                    Text(item.title, style: textTheme.titleSmall),
                    Text(item.body, style: bodyStyle),
                    if (item.contact case final contact?)
                      Semantics(
                        link: true,
                        child: GestureDetector(
                          onTap: () => openLink(context, contact.url),
                          child: Text.rich(
                            TextSpan(
                              text: '연락처: ',
                              children: [
                                TextSpan(
                                  text: contact.label,
                                  style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                  ),
                                ),
                              ],
                            ),
                            style: bodyStyle,
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
