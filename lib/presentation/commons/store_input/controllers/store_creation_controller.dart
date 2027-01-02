import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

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

    final store = applyFormTo(
      Store(
        id: _storeId,
        name: '',
        address: '',
        addressDetail: '',
        addressGuide: '',
        spaceOptions: [],
        memberInfos: [],
        waitingMemberInfos: [],
        inviteInfo: null,
      ),
    );

    return (store: store, color: state.color, memo: state.memo);
  }

  @override
  Future<bool> submit() => submitForm(
    label: '점포 생성',
    save: (data) => ref
        .read(storeUseCaseProvider)
        .createStore(store: data.store, color: data.color, memo: data.memo),
    onSaved: () {
      // 화면이 닫히는 동안 다시 열면 이 컨트롤러를 이어 쓰므로, 방금 만든 점포를 덮어쓰지 않게 한다
      _storeId = const Uuid().v4();
      ref.invalidate(currentUserProvider);
    },
  );
}
