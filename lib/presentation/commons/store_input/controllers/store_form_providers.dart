import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/states/store_form_state.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_creation_controller.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_form_controllerable.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_update_controller.dart';

/// 점포 폼의 상태. [storeToEdit]가 null이면 생성 폼, 있으면 그 점포의 수정 폼이다
ProviderListenable<StoreFormState> storeFormProviderOf(Store? storeToEdit) =>
    storeToEdit != null
    ? storeUpdateControllerProvider(storeToEdit)
    : storeCreationControllerProvider;

/// [storeFormProviderOf]와 같은 폼의 컨트롤러
ProviderListenable<StoreFormControllerable> storeFormNotifierOf(
  Store? storeToEdit,
) => storeToEdit != null
    ? storeUpdateControllerProvider(storeToEdit).notifier
    : storeCreationControllerProvider.notifier;
