import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';

class BodyTextField extends StatefulWidget {
  final String placeholder;
  final TextEditingController controller;
  final void Function(String)? onChanged;
  final int? maxLines;
  final bool autofocus;
  final bool showClearButton;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputType? keyboardType;
  final TextInputAction? returnButtonType;
  final bool autocorrect;

  const BodyTextField({
    super.key,
    required this.placeholder,
    required this.controller,
    this.onChanged,
    required this.maxLines,
    this.autofocus = false,
    this.showClearButton = false,
    this.inputFormatters,
    this.keyboardType,
    this.returnButtonType,
    this.autocorrect = false,
  });

  @override
  State<BodyTextField> createState() => _BodyTextFieldState();
}

class _BodyTextFieldState extends State<BodyTextField> {
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();

    _focusNode.addListener(_updateState);
    widget.controller.addListener(_updateState);
  }

  void _updateState() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focusNode.removeListener(_updateState);
    widget.controller.removeListener(_updateState);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final bool isVisible =
        widget.showClearButton &&
        _focusNode.hasFocus &&
        widget.controller.text.isNotEmpty;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: inputFormComponentHeight),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsetsDirectional.symmetric(
                  horizontal: horizontalPadding,
                ),
                hintText: widget.placeholder,
                hintStyle: textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.normal,
                  color: context.tertiaryLabel,
                ),
              ),
              textInputAction: widget.returnButtonType,
              cursorHeight: 20,
              controller: widget.controller,
              focusNode: _focusNode,
              textAlignVertical: TextAlignVertical.center,
              maxLines: widget.maxLines,
              autofocus: widget.autofocus,
              onChanged: widget.onChanged,
              inputFormatters: widget.inputFormatters,
              keyboardType: widget.keyboardType,
              autocorrect: widget.autocorrect,
              // 추천 단어는 끄지 않는다. 끄면 Flutter가 Android에 비밀번호를 보이게 입력하는 칸으로
              // 알리고, 삼성 키보드의 천지인은 그런 칸에서 자모를 합치지 않는다 (거 → ㄱㅓ)
              enableSuggestions: true,
              style: textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.normal,
              ),
            ),
          ),

          if (isVisible)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: horizontalPadding),
              child: SizedBox(
                width: 20,
                child: CupertinoButton(
                  padding: EdgeInsetsDirectional.zero,
                  onPressed: () {
                    widget.controller.clear();
                    widget.onChanged?.call('');
                  },
                  child: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    color: context.tertiaryLabel,
                    size: 18,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
