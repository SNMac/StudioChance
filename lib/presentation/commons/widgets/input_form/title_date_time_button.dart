import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/form_value_capsule.dart';

class TitleDateTimeButton extends StatefulWidget {
  final String title;
  final String content;
  final bool isOpen;
  final VoidCallback onPressed;

  final CupertinoDatePickerMode mode;
  final DateTime initialDateTime;
  final ValueChanged<DateTime> onDateTimeChanged;
  final bool use24hFormat;

  const TitleDateTimeButton({
    super.key,
    required this.title,
    required this.content,
    required this.isOpen,
    required this.onPressed,
    required this.initialDateTime,
    required this.onDateTimeChanged,
    this.mode = CupertinoDatePickerMode.time,
    this.use24hFormat = true,
  });

  @override
  State<TitleDateTimeButton> createState() => _TitleDateTimeButtonState();
}

class _TitleDateTimeButtonState extends State<TitleDateTimeButton> {
  /// 휠을 만들어 둘지. 휠은 글자 폭을 재느라 만드는 비용이 커서, 닫힌 채로 만들면 이 행이 있는
  /// 시트가 늦게 뜬다 (#120). 접히는 애니메이션이 끝날 때까지는 남겨 둔다
  late bool _isPickerBuilt = widget.isOpen;

  @override
  void didUpdateWidget(TitleDateTimeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isOpen) _isPickerBuilt = true;
  }

  void _onExpandAnimationEnd() {
    if (!widget.isOpen) setState(() => _isPickerBuilt = false);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    const double pickerHeight = 200.0;
    const double dividerHeight = 1.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: inputFormComponentHeight,
          child: CupertinoButton(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: horizontalPadding,
            ),
            onPressed: () {
              FocusManager.instance.primaryFocus?.unfocus();
              widget.onPressed();
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              children: [
                Text(widget.title, style: textTheme.bodyLarge),
                Flexible(
                  child: FormValueCapsule(
                    text: widget.content,
                    color: widget.isOpen
                        ? Theme.of(context).colorScheme.primary
                        : context.label,
                  ),
                ),
              ],
            ),
          ),
        ),

        ClipRect(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            height: widget.isOpen ? (pickerHeight + dividerHeight) : 0,
            onEnd: _onExpandAnimationEnd,

            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Column(
                children: [
                  // GroupedFormContainer의 행 구분선과 같은 좌우 여백
                  Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Divider(
                      height: dividerHeight,
                      thickness: 0.5,
                      color: context.separator,
                    ),
                  ),

                  SizedBox(
                    height: pickerHeight,
                    child: _isPickerBuilt
                        ? CupertinoDatePicker(
                            // mode별로 서로 다른 내부 State 클래스를 사용하므로(Flutter
                            // 프레임워크 제약), mode가 바뀔 때 key도 함께 바뀌어야 기존 State를
                            // 재사용하지 않고 새로 mount된다. 그렇지 않으면 "mode cannot change
                            // once it's built" 어설션이 발생한다.
                            //
                            // CupertinoDatePicker는 initialDateTime을 처음 mount할 때만 읽는다.
                            // 다 접히기 전에 다시 펼치면 휠이 남아 있으므로, 상대 피커가 이 값을
                            // 자동 조정했으면 예전 값에 머문다. 열 때마다 새로 mount해 현재 값을
                            // 보여준다 (열려 있는 동안은 key가 그대로라 스크롤 중 다시 mount되지
                            // 않는다).
                            key: ValueKey((widget.mode, widget.isOpen)),
                            mode: widget.mode,
                            initialDateTime: widget.initialDateTime,
                            use24hFormat: widget.use24hFormat,
                            onDateTimeChanged: widget.onDateTimeChanged,
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
