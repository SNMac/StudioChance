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
import 'package:studio_chance/presentation/commons/widgets/input_form/title_text_field.dart';
import 'package:studio_chance/presentation/commons/widgets/safe_area_with_padding.dart';
import 'package:studio_chance/router/router_path.dart';

class PaymentInfoInputScreen extends ConsumerStatefulWidget {
  const PaymentInfoInputScreen({super.key});

  @override
  ConsumerState<PaymentInfoInputScreen> createState() =>
      _PaymentInfoInputScreenState();
}

class _PaymentInfoInputScreenState
    extends ConsumerState<PaymentInfoInputScreen> {
  late final TextEditingController _bankNameController;
  late final TextEditingController _bankAccountNumberController;
  late final TextEditingController _bankAccountHolderController;
  late final TextEditingController _notesController;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _bankNameController = TextEditingController();
    _bankAccountNumberController = TextEditingController();
    _bankAccountHolderController = TextEditingController();
    _notesController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_isInitialized) {
      final storeToEdit = GoRouterState.of(context).extra as Store?;

      StoreFormState formState;
      if (storeToEdit != null) {
        formState = ref.read(storeUpdateControllerProvider(storeToEdit));
      } else {
        formState = ref.read(storeCreationControllerProvider);
      }

      _bankNameController.text = formState.bankName;
      _bankAccountNumberController.text = formState.bankAccountNumber;
      _bankAccountHolderController.text = formState.bankAccountHolder;
      _notesController.text = formState.paymentNotes;
      _isInitialized = true;
    }
  }

  @override
  void dispose() {
    _bankNameController.dispose();
    _bankAccountNumberController.dispose();
    _bankAccountHolderController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _applyInput(StoreFormControllerable notifier) {
    notifier.setBankName(_bankNameController.text);
    notifier.setBankAccountNumber(_bankAccountNumberController.text);
    notifier.setBankAccountHolder(_bankAccountHolderController.text);
    notifier.setPaymentNotes(_notesController.text);
  }

  /// 미리보기에 넘길 점포. 미리보기가 읽는 입금 정보만 채운다
  ///
  /// 폼 컨트롤러에 반영해 보여 주면 '완료'를 누르지 않고 나가도 입력이 폼에 남는다.
  /// 그래서 입력값을 담은 점포를 따로 넘긴다. ID가 비어 있어 수정 중인 점포의 폼과 섞이지 않는다
  Store _previewStore() => Store(
    id: '',
    name: '',
    address: '',
    addressDetail: '',
    addressGuide: '',
    memberInfos: const [],
    waitingMemberInfos: const [],
    spaceOptions: const [],
    inviteInfo: null,
    bankName: _bankNameController.text,
    bankAccountNumber: _bankAccountNumberController.text,
    bankAccountHolder: _bankAccountHolderController.text,
    paymentNotes: _notesController.text,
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
        title: '입금 정보',
        actions: [
          AppBarActionButton(
            label: '완료',
            onPressed: () {
              _applyInput(notifier);
              context.pop();
            },
          ),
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
                  TitleTextField(
                    title: '은행',
                    controller: _bankNameController,
                    returnButtonType: TextInputAction.next,
                  ),
                  TitleTextField(
                    title: '계좌번호',
                    controller: _bankAccountNumberController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    returnButtonType: TextInputAction.next,
                  ),
                  TitleTextField(
                    title: '예금주',
                    controller: _bankAccountHolderController,
                    returnButtonType: TextInputAction.next,
                  ),
                  MemoTextField(
                    placeholder: '입금 기한, 환불 규정, 현금영수증 안내 등',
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
                    title: '입금 안내문',
                    onPressed: () => SCRoute.paymentInstruction.pushChild(
                      context,
                      extra: _previewStore(),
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
