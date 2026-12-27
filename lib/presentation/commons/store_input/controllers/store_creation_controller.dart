import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

import 'package:studio_chance/common/utils/crash_context.dart';
import 'package:studio_chance/domain/entities/price_setting.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/domain/use_cases/store_use_case_provider.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_form_controllerable.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/states/store_form_state.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

part 'store_creation_controller.g.dart';

@riverpod
class StoreCreationController extends _$StoreCreationController
    with StoreFormMixin
    implements StoreFormControllerable {
  /// 만들 점포의 ID. 저장할 때마다 만들면, 저장됐는데 응답만 받지 못해 다시 저장할 때
  /// 점포가 하나 더 생긴다
  late String _storeId;

  @override
  StoreFormState build() {
    _storeId = const Uuid().v4();
    final defaultId = const Uuid().v4();
    return StoreFormState(
      color: StoreColor.red,
      spaceOptions: [
        SpaceOption(
          id: defaultId,
          name: '기본 공간',
          priceSetting: PriceSetting.empty(),
        ),
      ],
    );
  }

  @override
  ({Store store, StoreColor color, String memo})? getFormData() {
    if (!state.isValid) return null;

    final store = Store(
      id: _storeId,
      // 사용자가 끝에 친 공백이 그대로 저장되면 알림 문구 등에서 공백이
      // 겹친다. 중복 검사도 trim한 값으로 하므로 저장도 맞춘다.
      name: state.name.trim(),
      address: state.address,
      addressDetail: state.addressDetail,
      addressGuide: state.addressGuide,
      spaceOptions: state.spaceOptions,
      memberInfos: [],
      waitingMemberInfos: [],
      inviteInfo: null,
      bankName: state.bankName.isEmpty ? null : state.bankName,
      bankAccountNumber: state.bankAccountNumber.isEmpty
          ? null
          : state.bankAccountNumber,
      bankAccountHolder: state.bankAccountHolder.isEmpty
          ? null
          : state.bankAccountHolder,
      paymentNotes: state.paymentNotes.isEmpty ? null : state.paymentNotes,
      confirmationNotes: state.confirmationNotes.isEmpty
          ? null
          : state.confirmationNotes,
    );

    return (store: store, color: state.color, memo: state.memo);
  }

  @override
  Future<bool> submit() async {
    if (state.status.isLoading) return false;

    final data = getFormData();
    if (data == null) return false;

    // 저장하는 동안 알림을 눌러 화면을 떠나도 끝까지 처리한다
    final link = ref.keepAlive();
    final crashContext = ref.read(crashContextProvider)..actionStarted('점포 생성');
    state = state.copyWith(status: const AsyncLoading());

    try {
      final storeUseCase = ref.read(storeUseCaseProvider);

      final result = await storeUseCase.createStore(
        store: data.store,
        color: data.color,
        memo: data.memo,
      );
      final stackTrace = StackTrace.current;

      return result.fold<bool>(
        (exception) {
          crashContext.actionFailed('점포 생성', exception);
          state = state.copyWith(status: AsyncError(exception, stackTrace));
          return false;
        },
        (_) {
          // 화면이 닫히는 동안 다시 열면 이 컨트롤러를 이어 쓰므로, 방금 만든 점포를 덮어쓰지 않게 한다
          _storeId = const Uuid().v4();
          ref.invalidate(currentUserProvider);
          crashContext.actionSucceeded('점포 생성');
          state = state.copyWith(status: const AsyncData(null));
          return true;
        },
      );
    } catch (e, st) {
      crashContext.actionFailed('점포 생성', e);
      state = state.copyWith(status: AsyncError(e, st));
      // Either에 담기지 않은 예외는 예상하지 못한 오류라 Crashlytics에 남긴다 (`ActionRunner`와 같다)
      Zone.current.handleUncaughtError(e, st);
      return false;
    } finally {
      link.close();
    }
  }
}
