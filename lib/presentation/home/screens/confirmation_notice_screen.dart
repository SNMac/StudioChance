import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studio_chance/domain/entities/reservation.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/presentation/commons/extensions/phone_formatter.dart';
import 'package:studio_chance/presentation/commons/extensions/reservation_period_formatter.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/states/store_form_state.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_form_providers.dart';
import 'package:studio_chance/presentation/commons/widgets/store_load_failure.dart';
import 'package:studio_chance/presentation/home/widgets/notice_scaffold.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';

class ConfirmationNoticeScreen extends ConsumerWidget {
  /// [reservation]이 null이면 프리뷰 모드
  /// [previewStoreToEdit] — 미리보기에 보여 줄 입력값(이용 장소·안내)만 담은 점포. 입력 화면이 넘긴다
  const ConfirmationNoticeScreen({
    super.key,
    this.reservation,
    this.previewStoreToEdit,
  });

  static const _title = '확정 안내문';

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

    // 장소가 빠진 안내문을 고객에게 보내지 않도록 점포를 읽었을 때만 안내문을 보여 준다
    return NoticeScaffold(
      title: _title,
      text: store == null ? null : _buildText(store),
      placeholder: switch (storeAsync) {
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

  /// 제목은 점포가 직접 쓰므로 붙이지 않는다
  String _buildNotesSection(String notes) => notes.isEmpty ? '' : '\n$notes\n';

  String _buildPreviewText(StoreFormState formState) {
    final addressParts = [
      formState.address,
      formState.addressDetail,
      formState.addressGuide,
    ].where((s) => s.isNotEmpty).join(' ');

    return _buildTemplate(
      storeName: '{점포명}',
      customerName: '{예약자명}',
      customerPhone: '{예약자 전화번호}',
      period: '{yyyy}년 {mm}월 {dd}일 ({요일}) {hh}시 ~ {hh}시 ({n}시간)',
      headCount: '{예약 인원}',
      place: addressParts.isEmpty ? '{이용 장소}' : addressParts,
      notes: formState.confirmationNotes,
    );
  }

  String _buildText(Store store) {
    final r = reservation!;
    final addressParts = [
      store.address,
      store.addressDetail,
      store.addressGuide,
    ].where((s) => s.isNotEmpty).join(' ');

    return _buildTemplate(
      storeName: r.storeSummary.name,
      customerName: r.customerName,
      customerPhone: r.customerPhone.formattedPhone,
      period: r.noticePeriod,
      headCount: '${r.headCount}',
      place: addressParts,
      notes: store.confirmationNotes ?? '',
    );
  }

  /// 미리보기와 실제 안내문이 함께 쓰는 문안
  String _buildTemplate({
    required String storeName,
    required String customerName,
    required String customerPhone,
    required String period,
    required String headCount,
    required String place,
    required String notes,
  }) {
    final notesSection = _buildNotesSection(notes);

    return '[$storeName 예약 확정 안내]\n'
        '안녕하세요, $storeName입니다.\n'
        '\n'
        '입금 확인이 완료되어 예약이 확정되었습니다. 예약 정보를 아래에 다시 한 번 안내드립니다.\n'
        '\n'
        '• 예약자명: $customerName\n'
        '• 예약자 전화번호: $customerPhone\n'
        '• 예약 시간: $period\n'
        '• 예약 인원: $headCount인\n'
        '• 이용 장소: $place\n'
        '$notesSection'
        '\n'
        '이용해 주셔서 감사합니다! 좋은 시간 보내세요. 🙇‍♂️';
  }
}
