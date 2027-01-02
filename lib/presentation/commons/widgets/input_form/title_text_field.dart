import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/text_style_extension.dart';

class TitleTextField extends StatelessWidget {
  final String title;
  final String? placeholder;
  final TextEditingController? controller;
  final void Function(String)? onChanged;
  final FocusNode? focusNode;
  final bool autofocus;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputType? keyboardType;
  final TextInputAction? returnButtonType;
  final bool autocorrect;

  /// true면 입력한 값에 고정 폭 숫자를 쓴다 (예: 추가 요금/할인)
  final bool useTabularFigures;

  const TitleTextField({
    super.key,
    required this.title,
    this.placeholder,
    this.controller,
    this.onChanged,
    this.focusNode,
    this.autofocus = false,
    this.inputFormatters,
    this.keyboardType,
    this.returnButtonType,
    this.autocorrect = false,
    this.useTabularFigures = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final valueStyle = textTheme.bodyLarge?.copyWith(
      fontWeight: FontWeight.normal,
    );

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: horizontalPadding,
      ),
      child: SizedBox(
        height: inputFormComponentHeight,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 8,
          children: [
            Text(title, style: textTheme.bodyLarge),
            Expanded(
              child: TextField(
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsetsDirectional.zero,
                  hintText: placeholder ?? title,
                  hintStyle: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.normal,
                    color: context.tertiaryLabel,
                  ),
                ),
                cursorHeight: 20,
                controller: controller,
                focusNode: focusNode,
                textAlign: TextAlign.end,
                textAlignVertical: TextAlignVertical.center,
                textInputAction: returnButtonType,
                autofocus: autofocus,
                onChanged: onChanged,
                inputFormatters: inputFormatters,
                keyboardType: keyboardType,
                autocorrect: autocorrect,
                // 끄면 안 되는 이유는 BodyTextField 주석
                enableSuggestions: true,
                style: useTabularFigures
                    ? valueStyle?.tabularFigures
                    : valueStyle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
