import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/nickname_input/controllers/nickname_form_controller.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/app_bar_action_button.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/custom_app_bar.dart';
import 'package:studio_chance/presentation/commons/widgets/app_text.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/body_text_field.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/commons/widgets/safe_area_with_padding.dart';

class NicknameFormScreen extends ConsumerStatefulWidget {
  /// 초기 닉네임 (수정 모드일 때 사용)
  final String? initialNickname;

  /// 앱바 제목 (기본값: '닉네임 설정')
  final String title;

  /// 완료 버튼 텍스트 (기본값: '완료')
  final String submitLabel;

  /// 완료 버튼 눌렀을 때 실행될 콜백 (입력된 닉네임을 전달)
  final Future<void> Function(String nickname) onComplete;

  /// 저장하는 중인지. 완료 버튼을 끈다
  final bool isSaving;

  const NicknameFormScreen({
    super.key,
    this.initialNickname,
    this.title = '닉네임 변경',
    this.submitLabel = '완료',
    required this.onComplete,
    this.isSaving = false,
  });

  @override
  ConsumerState<NicknameFormScreen> createState() => _NicknameFormScreenState();
}

class _NicknameFormScreenState extends ConsumerState<NicknameFormScreen> {
  late final TextEditingController _nicknameController;

  @override
  void initState() {
    super.initState();
    _nicknameController = TextEditingController(text: widget.initialNickname);
    _nicknameController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final provider = nicknameFormControllerProvider(widget.initialNickname);
    final state = ref.watch(provider);
    final notifier = ref.read(provider.notifier);

    Color descriptionColor() {
      if (_nicknameController.text.isEmpty) {
        return context.secondaryLabel;
      } else if (state.isValid) {
        return context.systemGreen;
      } else {
        return context.systemRed;
      }
    }

    return Scaffold(
      appBar: CustomAppBar(
        title: widget.title,
        actions: [
          AppBarActionButton(
            label: widget.submitLabel,
            onPressed: state.isValid && !widget.isSaving
                ? () => widget.onComplete(state.nickname)
                : null,
          ),
        ],
      ),
      body: SafeAreaWithPadding(
        child: Column(
          children: [
            GroupedFormContainer(
              header: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('사용하실 닉네임을 입력해 주세요', style: textTheme.titleLarge),
                  const SizedBox(height: 12),
                ],
              ),

              footer: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: horizontalPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 4),
                    AppText(
                      '$maxNicknameCharCount자 이내 한글·영문·숫자 사용가능\n띄어쓰기, 특수문자 사용 불가',
                      style: textTheme.labelLarge?.copyWith(
                        color: descriptionColor(),
                      ),
                    ),
                  ],
                ),
              ),

              children: [
                BodyTextField(
                  controller: _nicknameController,
                  maxLines: 1,
                  autofocus: true,
                  showClearButton: true,
                  placeholder: '닉네임',
                  onChanged: notifier.onNicknameChanged,
                  inputFormatters: [
                    // 공백이나 특수문자가 섞인 글을 붙여넣어도 허용하는 글자가 잘리지 않게 먼저 거른다
                    FilteringTextInputFormatter.allow(
                      // 천지인 키보드가 조합 중에 쓰는 아래아와 첫가끝 자모를 지우면 글자가 만들어지지 않는다
                      RegExp(r'[a-zA-Z0-9가-힣ㄱ-ㅎㅏ-ㅣ\u1100-\u11FF\u318D]'),
                    ),
                    LengthLimitingTextInputFormatter(10),
                  ],
                ),
              ],
            ),

            const Spacer(),
          ],
        ),
      ),
    );
  }
}
