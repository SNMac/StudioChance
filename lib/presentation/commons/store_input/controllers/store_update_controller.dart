import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_form_controllerable.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/states/store_form_state.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';
import 'package:studio_chance/presentation/providers/store_detail_provider.dart';

part 'store_update_controller.g.dart';

@riverpod
class StoreUpdateController extends _$StoreUpdateController
    with StoreFormMixin
    implements StoreFormControllerable {
  /// 수정 폼을 연 시점의 점포. 저장 시 동시 수정 판정의 기준이 되며(D13),
  /// 충돌 후 [reloadLatest]하면 그때 불러온 점포로 바뀐다
  late Store _original;

  @override
  StoreFormState build(Store store) {
    _original = store;
    return _stateOf(store);
  }

  StoreFormState _stateOf(Store store) {
    final storeInfo = ref
        .read(currentUserProvider)
        .value
        ?.storeInfoOf(store.id);
    final color = storeInfo?.color ?? StoreColor.red;
    final memo = storeInfo?.memo ?? '';

    return StoreFormState(
      name: store.name,
      address: store.address,
      addressDetail: store.addressDetail,
      addressGuide: store.addressGuide,
      memo: memo,
      color: color,
      spaceOptions: store.spaceOptions,
      bankName: store.bankName ?? '',
      bankAccountNumber: store.bankAccountNumber ?? '',
      bankAccountHolder: store.bankAccountHolder ?? '',
      paymentNotes: store.paymentNotes ?? '',
      confirmationNotes: store.confirmationNotes ?? '',
    );
  }

  @override
  ({Store store, StoreColor color, String memo})? getFormData() {
    if (!state.isValid) return null;

    return (
      store: applyFormTo(_original),
      color: state.color,
      memo: state.memo,
    );
  }

  @override
  Future<bool> submit() => submitForm(
    label: '점포 수정',
    // 색상·메모는 수정 폼에 없다 (점포 상세 '내 설정'에서 고친다)
    save: (data) => ref
        .read(storeUseCaseProvider)
        .updateStore(original: _original, store: data.store),
    onSaved: () {
      // 점포명·색상·메모는 사용자의 점포 항목(storeInfos)에서 읽어 화면에 보여준다
      ref.invalidate(currentUserProvider);
      ref.invalidate(storeDetailProvider(_original.id));
    },
  );

  /// 다른 관리자가 먼저 저장해 충돌했을 때 최신 점포로 폼을 다시 채운다.
  /// 사용자가 고친 내용은 버린다 — 요금표는 중첩 구조라 병합하면 상대의 변경이 조용히 사라진다
  Future<void> reloadLatest() async {
    state = state.copyWith(status: const AsyncLoading());

    final result = await ref
        .read(storeUseCaseProvider)
        .getStoreForEdit(_original.id);
    if (!ref.mounted) return;
    final stackTrace = StackTrace.current;
    result.fold(
      (exception) =>
          state = state.copyWith(status: AsyncError(exception, stackTrace)),
      (latest) {
        _original = latest;
        state = _stateOf(latest);
      },
    );
  }
}
