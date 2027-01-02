import 'dart:async';

import 'package:characters/characters.dart';
import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

import 'package:studio_chance/common/utils/crash_context.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/domain/entities/day_group.dart';
import 'package:studio_chance/domain/entities/price_setting.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/common/enums/store_color.dart';
import 'package:studio_chance/common/enums/weekday.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/states/store_form_state.dart';

/// 생성/수정 컨트롤러가 공통으로 구현해야 할 인터페이스.
/// 공통 로직은 `StoreFormMixin`으로 재사용한다 (D7)
abstract interface class StoreFormControllerable {
  void setName(String name);
  void setAddress(String address);
  void setAddressDetail(String addressDetail);
  void setAddressGuide(String addressGuide);
  void setMemo(String memo);
  void setColor(StoreColor color);
  void setBankName(String bankName);
  void setBankAccountNumber(String bankAccountNumber);
  void setBankAccountHolder(String bankAccountHolder);
  void setPaymentNotes(String paymentNotes);
  void setConfirmationNotes(String confirmationNotes);

  // ── SpaceOption CRUD ──────────────────────────────────────────────────────

  void addSpaceOption();
  void removeSpaceOption(int spaceIndex);
  void setSpaceOptionName(int spaceIndex, String name);
  void copySpaceOption(int spaceIndex);

  // ── DayGroup 관리 (spaceIndex 기반) ───────────────────────────────────────

  void addDayGroup(int spaceIndex);
  void copyDayGroup(int spaceIndex, int groupIndex);
  void removeDayGroup(int spaceIndex, int groupIndex);

  /// 특정 그룹(groupIndex)의 특정 요일(day)을 토글(추가/삭제)
  void toggleDayGroupDay(int spaceIndex, int groupIndex, Weekday day);
  void setDayGroup(int spaceIndex, int groupIndex, DayGroup dayGroup);

  /// 현재 폼 데이터를 반환 (유효하지 않으면 null)
  ({Store store, StoreColor color, String memo})? getFormData();

  /// API 요청 실행. 저장에 성공하면 true — 실패 원인은 `state.status`의 에러로 남는다
  Future<bool> submit();
}

mixin StoreFormMixin {
  Ref get ref;
  StoreFormState get state;
  set state(StoreFormState value);
  ({Store store, StoreColor color, String memo})? getFormData();

  void setName(String name) => state = state.copyWith(name: name);
  void setAddress(String address) => state = state.copyWith(address: address);
  void setAddressDetail(String addressDetail) =>
      state = state.copyWith(addressDetail: addressDetail);
  void setAddressGuide(String addressGuide) =>
      state = state.copyWith(addressGuide: addressGuide);
  void setMemo(String memo) => state = state.copyWith(memo: memo);
  void setColor(StoreColor color) => state = state.copyWith(color: color);
  void setBankName(String bankName) =>
      state = state.copyWith(bankName: bankName);
  void setBankAccountNumber(String bankAccountNumber) =>
      state = state.copyWith(bankAccountNumber: bankAccountNumber);
  void setBankAccountHolder(String bankAccountHolder) =>
      state = state.copyWith(bankAccountHolder: bankAccountHolder);
  void setPaymentNotes(String paymentNotes) =>
      state = state.copyWith(paymentNotes: paymentNotes);
  void setConfirmationNotes(String confirmationNotes) =>
      state = state.copyWith(confirmationNotes: confirmationNotes);

  // ── SpaceOption CRUD ──────────────────────────────────────────────────────

  void addSpaceOption() {
    final newId = const Uuid().v4();
    final newSpace = SpaceOption(
      id: newId,
      name: '',
      priceSetting: PriceSetting.empty(),
    );
    state = state.copyWith(spaceOptions: [...state.spaceOptions, newSpace]);
  }

  void removeSpaceOption(int spaceIndex) {
    final current = [...state.spaceOptions];
    if (current.length > 1) {
      current.removeAt(spaceIndex);
    } else {
      current[spaceIndex] = current[spaceIndex].copyWith(
        priceSetting: PriceSetting.empty(),
      );
    }
    state = state.copyWith(spaceOptions: current);
  }

  void setSpaceOptionName(int spaceIndex, String name) {
    if (spaceIndex >= state.spaceOptions.length) return;
    final current = [...state.spaceOptions];
    current[spaceIndex] = current[spaceIndex].copyWith(name: name);
    state = state.copyWith(spaceOptions: current);
  }

  void copySpaceOption(int spaceIndex) {
    if (spaceIndex >= state.spaceOptions.length) return;
    final current = [...state.spaceOptions];
    final target = current[spaceIndex];
    final newId = const Uuid().v4();
    final copied = target.copyWith(
      id: newId,
      name: _copiedSpaceName(target.name),
    );
    current.insert(spaceIndex + 1, copied);
    state = state.copyWith(spaceOptions: current);
  }

  /// 복사한 공간의 이름. 입력칸의 글자 수 제한을 넘지 않게 원래 이름의 뒤쪽을 자른다
  String _copiedSpaceName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '';
    const suffix = ' (복사)';
    // 자른 자리가 공백이면 접미사의 공백과 겹친다
    final kept = trimmed.characters
        .take(maxSpaceNameCharCount - suffix.characters.length)
        .string
        .trimRight();
    return '$kept$suffix';
  }

  // ── DayGroup 관리 ─────────────────────────────────────────────────────────

  /// [spaceIndex] 공간의 요일 그룹 사본을 [update]로 고쳐 저장한다. null을 돌려주면 그대로 둔다
  void _updateDayGroups(
    int spaceIndex,
    List<DayGroup>? Function(List<DayGroup> groups) update,
  ) {
    if (spaceIndex >= state.spaceOptions.length) return;
    final spaces = [...state.spaceOptions];
    final space = spaces[spaceIndex];
    final groups = update([...space.priceSetting.dayGroups]);
    if (groups == null) return;

    spaces[spaceIndex] = space.copyWith(
      priceSetting: space.priceSetting.copyWith(dayGroups: groups),
    );
    state = state.copyWith(spaceOptions: spaces);
  }

  void addDayGroup(int spaceIndex) =>
      _updateDayGroups(spaceIndex, (groups) => groups..add(DayGroup.empty()));

  void copyDayGroup(int spaceIndex, int groupIndex) =>
      _updateDayGroups(spaceIndex, (groups) {
        if (groupIndex < 0 || groupIndex >= groups.length) return null;
        return groups
          ..insert(groupIndex + 1, groups[groupIndex].copyWith(days: []));
      });

  void removeDayGroup(int spaceIndex, int groupIndex) =>
      _updateDayGroups(spaceIndex, (groups) {
        if (groups.length > 1) {
          groups.removeAt(groupIndex);
        } else {
          groups[groupIndex] = DayGroup.empty();
        }
        return groups;
      });

  void toggleDayGroupDay(int spaceIndex, int groupIndex, Weekday day) =>
      _updateDayGroups(spaceIndex, (groups) {
        if (groupIndex >= groups.length) return null;
        final days = [...groups[groupIndex].days];
        if (!days.remove(day)) days.add(day);
        groups[groupIndex] = groups[groupIndex].copyWith(days: days);
        return groups;
      });

  void setDayGroup(int spaceIndex, int groupIndex, DayGroup dayGroup) =>
      _updateDayGroups(spaceIndex, (groups) {
        if (groupIndex < 0 || groupIndex >= groups.length) return null;
        groups[groupIndex] = dayGroup;
        return groups;
      });

  // ── 저장 ──────────────────────────────────────────────────────────────────

  /// [base]에 입력한 값을 채운 점포
  ///
  /// 안내 문구를 뺀 입력은 앞뒤 공백을 떼고 저장한다. 그대로 저장하면 알림·안내문에서 공백이
  /// 겹치고, 스크린샷 자동 입력이 읽은 공간명과 맞지 않는다. 필수 입력과 이름 중복도 공백을 뗀
  /// 값으로 검사한다. 안내 문구는 줄바꿈까지 쓴 그대로 보여 주므로 떼지 않는다
  Store applyFormTo(Store base) => base.copyWith(
    name: state.name.trim(),
    address: state.address.trim(),
    addressDetail: state.addressDetail.trim(),
    addressGuide: state.addressGuide.trim(),
    spaceOptions: [
      for (final space in state.spaceOptions)
        space.copyWith(name: space.name.trim()),
    ],
    bankName: _trimmedOrNull(state.bankName),
    bankAccountNumber: _trimmedOrNull(state.bankAccountNumber),
    bankAccountHolder: _trimmedOrNull(state.bankAccountHolder),
    paymentNotes: state.paymentNotes.isEmpty ? null : state.paymentNotes,
    confirmationNotes: state.confirmationNotes.isEmpty
        ? null
        : state.confirmationNotes,
  );

  String? _trimmedOrNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// 입력한 값을 [save]로 저장한다. [label]은 오류 보고에 남길 액션 이름이고, [onSaved]는
  /// 저장에 성공했을 때 상태를 바꾸기 전에 부른다
  Future<bool> submitForm({
    required String label,
    required Future<Either<Exception, Object?>> Function(
      ({Store store, StoreColor color, String memo}) data,
    )
    save,
    required void Function() onSaved,
  }) async {
    if (state.status.isLoading) return false;

    final data = getFormData();
    if (data == null) return false;

    // 저장하는 동안 알림을 눌러 화면을 떠나도 끝까지 처리한다
    final link = ref.keepAlive();
    final crashContext = ref.read(crashContextProvider)..actionStarted(label);
    state = state.copyWith(status: const AsyncLoading());

    try {
      final result = await save(data);
      final stackTrace = StackTrace.current;

      return result.fold<bool>(
        (exception) {
          crashContext.actionFailed(label, exception);
          state = state.copyWith(status: AsyncError(exception, stackTrace));
          return false;
        },
        (_) {
          onSaved();
          crashContext.actionSucceeded(label);
          state = state.copyWith(status: const AsyncData(null));
          return true;
        },
      );
    } catch (e, st) {
      crashContext.actionFailed(label, e);
      state = state.copyWith(status: AsyncError(e, st));
      // Either에 담기지 않은 예외는 예상하지 못한 오류라 Crashlytics에 남긴다 (`ActionRunner`와 같다)
      Zone.current.handleUncaughtError(e, st);
      return false;
    } finally {
      link.close();
    }
  }
}
