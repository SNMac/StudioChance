import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studio_chance/constants/ui_constants.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/presentation/commons/extensions/context_colors.dart';
import 'package:studio_chance/presentation/commons/extensions/phone_formatter.dart';
import 'package:studio_chance/presentation/commons/extensions/price_formatter.dart';
import 'package:studio_chance/presentation/commons/extensions/reservation_period_formatter.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/states/store_form_state.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_form_providers.dart';
import 'package:studio_chance/presentation/commons/widgets/app_text.dart';
import 'package:studio_chance/presentation/commons/widgets/store_load_failure.dart';
import 'package:studio_chance/presentation/home/widgets/notice_scaffold.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';

class PaymentInstructionScreen extends ConsumerWidget {
  /// [reservation]이 null이면 미리보기 모드
  /// [previewStoreToEdit] — 미리보기에 보여 줄 입력값(입금 정보)만 담은 점포. 입력 화면이 넘긴다
  const PaymentInstructionScreen({
    super.key,
    this.reservation,
    this.previewStoreToEdit,
  });

  static const _title = '입금 안내문';

  final Reservation? reservation;
  final Store? previewStoreToEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (reservation == null) {
      final formState = ref.watch(storeFormProviderOf(previewStoreToEdit));
      return NoticeScaffold(title: _title, text: _buildPreviewText(formState));
    }

    final storeId = reservation!.storeSummary.id;
    final storeAsync = ref.watch(storeDetailProvider(storeId));
    final store = storeAsync.value;

    // 계좌가 빠진 안내문을 고객에게 보내지 않도록 점포에서 계좌번호를 읽었을 때만 안내문을 보여 준다
    return NoticeScaffold(
      title: _title,
      text: store == null || _isBlank(store.bankAccountNumber)
          ? null
          : _buildText(reservation!, store),
      placeholder: switch (storeAsync) {
        // 다시 읽지 못했어도 이전에 읽은 점포가 있으면 그 값으로 판단한다
        AsyncValue(value: Store()) => const _AccountNotRegistered(),
        AsyncValue(hasError: true) => StoreLoadFailure(
          storeId: storeId,
          title: '점포 정보를 불러오지 못했습니다',
        ),
        // 점포가 없거나 읽을 권한이 없어졌다. 다시 시도해도 같으므로 알리기만 한다
        AsyncValue(hasValue: true) => const Text('이 점포를 볼 수 없습니다'),
        _ => null,
      },
    );
  }

  /// 점포가 쓴 그대로 넣고 앞뒤 문구와 빈 줄로 띄운다
  String _buildNotesSection(String notes) => notes.isEmpty ? '' : '\n$notes\n';

  String _buildPreviewText(StoreFormState formState) {
    final bankName = formState.bankName.isEmpty ? '{은행}' : formState.bankName;
    final accountNumber = formState.bankAccountNumber.isEmpty
        ? '{계좌번호}'
        : formState.bankAccountNumber;
    final accountHolder = formState.bankAccountHolder.isEmpty
        ? '{예금주}'
        : formState.bankAccountHolder;

    return _buildTemplate(
      storeName: '{점포명}',
      customerName: '{예약자명}',
      customerPhone: '{예약자 전화번호}',
      period: '{yyyy}년 {mm}월 {dd}일 ({요일}) {hh}시 ~ {hh}시 ({n}시간)',
      headCount: '{예약 인원}',
      price: '{요금}',
      account: '$bankName $accountNumber ($accountHolder)',
      notes: formState.paymentNotes,
    );
  }

  bool _isBlank(String? value) => value == null || value.trim().isEmpty;

  /// 은행과 예금주는 입력하지 않았을 수 있어 입력한 것만 이어 붙인다
  String _buildAccount(Store store) => [
    if (!_isBlank(store.bankName)) store.bankName,
    store.bankAccountNumber,
    if (!_isBlank(store.bankAccountHolder)) '(${store.bankAccountHolder})',
  ].join(' ');

  String _buildText(Reservation r, Store store) => _buildTemplate(
    storeName: r.storeSummary.name,
    customerName: r.customerName,
    customerPhone: r.customerPhone.formattedPhone,
    period: r.noticePeriod,
    headCount: '${r.headCount}',
    price: r.totalPrice.formattedAmount,
    account: _buildAccount(store),
    notes: store.paymentNotes ?? '',
  );

  /// 미리보기와 실제 안내문이 함께 쓰는 문안
  String _buildTemplate({
    required String storeName,
    required String customerName,
    required String customerPhone,
    required String period,
    required String headCount,
    required String price,
    required String account,
    required String notes,
  }) {
    final notesSection = _buildNotesSection(notes);

    return '[$storeName 예약 입금 안내]\n'
        '안녕하세요, $storeName입니다.\n'
        '\n'
        '아래 내용으로 예약이 진행되었으며, 입금을 완료해 주시면 예약이 확정됩니다.\n'
        '\n'
        '• 예약자명: $customerName\n'
        '• 예약자 전화번호: $customerPhone\n'
        '• 예약 시간: $period\n'
        '• 예약 인원: $headCount인\n'
        '• 요금 안내: $price원\n'
        '\n'
        '✔ 입금 계좌: $account\n'
        '$notesSection'
        '\n'
        '예약자와 실제 이용자의 이름 및 전화번호가 다를 경우 미리 알려 주세요.\n'
        '입금 확인 후 예약 확정 안내를 드리겠습니다.\n'
        '\n'
        '감사합니다.';
  }
}

/// 계좌번호를 등록하지 않은 점포의 안내. 스태프와 뷰어도 보므로 누가 어디서 등록하는지 알린다
class _AccountNotRegistered extends StatelessWidget {
  const _AccountNotRegistered();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: horizontalPadding,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          AppText(
            '입금 정보를 먼저 등록해 주세요',
            style: textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          AppText(
            '점포 정보 수정의 입금 정보에서 관리자가 등록할 수 있습니다',
            style: textTheme.labelLarge?.copyWith(
              color: context.secondaryLabel,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
