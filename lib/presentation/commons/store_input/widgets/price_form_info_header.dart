import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';

/// 요일별·시간별 요금 설정의 첫 카드 위에 붙는 제목. 누르면 [description]을 확인 창으로 보여준다
class PriceFormInfoHeader extends StatelessWidget {
  const PriceFormInfoHeader({
    super.key,
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: horizontalPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CupertinoButton(
            alignment: Alignment.centerLeft,
            minimumSize: Size.zero,
            padding: EdgeInsets.zero,
            onPressed: () => showCustomAlertDialog(
              context: context,
              title: title,
              content: description,
              showCancel: false,
            ),
            child: Row(
              spacing: 4,
              children: [
                Icon(
                  CupertinoIcons.info,
                  size: 12,
                  color: context.secondaryLabel,
                ),
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: context.secondaryLabel),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
