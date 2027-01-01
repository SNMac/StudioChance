import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/states/store_form_state.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_creation_controller.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_form_controllerable.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_update_controller.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/app_bar_action_button.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/custom_app_bar.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/grouped_form_container.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/memo_text_field.dart';
import 'package:studio_chance/presentation/commons/widgets/input_form/text_action_button.dart';
import 'package:studio_chance/presentation/commons/widgets/safe_area_with_padding.dart';
import 'package:studio_chance/router/router_path.dart';

class StoreGuideInputScreen extends ConsumerStatefulWidget {
  const StoreGuideInputScreen({super.key});

  @override
  ConsumerState<StoreGuideInputScreen> createState() =>
      _StoreGuideInputScreenState();
}

class _StoreGuideInputScreenState extends ConsumerState<StoreGuideInputScreen> {
  late final TextEditingController _notesController;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_isInitialized) {
      final storeToEdit = GoRouterState.of(context).extra as Store?;
      _notesController.text = _readForm(storeToEdit).confirmationNotes;
      _isInitialized = true;
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  StoreFormState _readForm(Store? storeToEdit) => storeToEdit != null
      ? ref.read(storeUpdateControllerProvider(storeToEdit))
      : ref.read(storeCreationControllerProvider);

  void _save(StoreFormControllerable notifier) {
    notifier.setConfirmationNotes(_notesController.text);
    context.pop();
  }

  /// 미리보기에 넘길 점포. 미리보기가 읽는 이용 장소와 안내만 채운다
  ///
  /// 폼 컨트롤러에 반영해 보여 주면 '완료'를 누르지 않고 나가도 입력이 폼에 남는다.
  /// 그래서 입력값을 담은 점포를 따로 넘긴다. ID가 비어 있어 수정 중인 점포의 폼과 섞이지 않는다
  Store _previewStore(StoreFormState formState) => Store(
    id: '',
    name: '',
    address: formState.address,
    addressDetail: formState.addressDetail,
    addressGuide: formState.addressGuide,
    memberInfos: const [],
    waitingMemberInfos: const [],
    spaceOptions: const [],
    inviteInfo: null,
    confirmationNotes: _notesController.text,
  );

  @override
  Widget build(BuildContext context) {
    final storeToEdit = GoRouterState.of(context).extra as Store?;

    final StoreFormControllerable notifier;
    if (storeToEdit != null) {
      notifier = ref.read(storeUpdateControllerProvider(storeToEdit).notifier);
    } else {
      notifier = ref.read(storeCreationControllerProvider.notifier);
    }

    return Scaffold(
      appBar: CustomAppBar(
        title: '이용 안내',
        actions: [
          AppBarActionButton(label: '완료', onPressed: () => _save(notifier)),
        ],
      ),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: SafeAreaWithPadding(
          child: Column(
            spacing: 20,
            children: [
              GroupedFormContainer(
                children: [
                  MemoTextField(
                    placeholder: '출입 방법, 주의사항, 퇴실 체크리스트 등',
                    controller: _notesController,
                    maxLength: maxGuideNotesCharCount,
                    maxDisplayLines: 15,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(maxGuideNotesCharCount),
                    ],
                  ),
                ],
              ),
              GroupedFormContainer(
                children: [
                  TextActionButton(
                    title: '확정 안내문',
                    onPressed: () => SCRoute.confirmationNotice.pushChild(
                      context,
                      extra: _previewStore(_readForm(storeToEdit)),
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
