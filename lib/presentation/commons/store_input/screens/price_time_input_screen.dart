import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import 'package:studio_chance/domain/entities/day_group.dart';
import 'package:studio_chance/domain/entities/headcount_rule.dart';
import 'package:studio_chance/domain/entities/space_option.dart';
import 'package:studio_chance/domain/entities/store.dart';
import 'package:studio_chance/domain/entities/time_slot.dart';
import 'package:studio_chance/presentation/commons/extensions/day_group_formatter.dart';
import 'package:studio_chance/presentation/commons/extensions/time_formatter.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_creation_controller.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_form_controllerable.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_update_controller.dart';
import 'package:studio_chance/presentation/commons/store_input/widgets/headcount_input_form.dart';
import 'package:studio_chance/presentation/commons/store_input/widgets/time_slot_input_form.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/app_bar_action_button.dart';
import 'package:studio_chance/presentation/commons/widgets/app_bar/custom_app_bar.dart';
import 'package:studio_chance/presentation/commons/widgets/custom_alert_dialog.dart';
import 'package:studio_chance/presentation/commons/widgets/safe_area_with_padding.dart';

class PriceTimeInputScreen extends ConsumerStatefulWidget {
  const PriceTimeInputScreen({super.key});

  @override
  ConsumerState<PriceTimeInputScreen> createState() =>
      _PriceTimeInputScreenState();
}

class _PriceTimeInputScreenState extends ConsumerState<PriceTimeInputScreen> {
  late final ScrollController _scrollController;

  late HeadcountRule _currentHeadcountRule;

  /// 편집 중인 시간대. id는 이 화면에서만 쓰는 입력 폼의 key다 — 없으면 중간 시간대를
  /// 지우거나 복사했을 때 입력란에 다른 시간대의 요금이 남는다
  late List<({String id, TimeSlot slot})> _currentTimeSlots;

  bool _isHeadcountValid = false;
  bool _isInitialized = false;

  /// 현재 열린 picker: (slotIndex, isStart). null이면 모두 닫힘.
  ({int slotIndex, bool isStart})? _openPicker;

  /// 초기 데이터 로드 (최초 1회)
  void _initializeData(DayGroup currentGroup) {
    if (_isInitialized) return;

    _currentHeadcountRule = currentGroup.headcountRule;
    _currentTimeSlots = currentGroup.timeSlots.map(_withNewId).toList();

    _isHeadcountValid =
        _currentHeadcountRule.headcountBase != -1 &&
        _currentHeadcountRule.headcountExtraPrice != -1;

    _isInitialized = true;
  }

  ({String id, TimeSlot slot}) _withNewId(TimeSlot slot) =>
      (id: const Uuid().v4(), slot: slot);

  void _scrollAfterBuild({bool toBottom = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final target = toBottom
          ? _scrollController.position.maxScrollExtent
          : (_scrollController.offset + 300).clamp(
              0.0,
              _scrollController.position.maxScrollExtent,
            );
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  void _togglePicker(int slotIndex, {required bool isStart}) {
    setState(() {
      if (_openPicker?.slotIndex == slotIndex &&
          _openPicker?.isStart == isStart) {
        _openPicker = null;
      } else {
        _openPicker = (slotIndex: slotIndex, isStart: isStart);
      }
    });
  }

  void _addLocalTimeSlot() {
    FocusScope.of(context).unfocus();
    final pickerWasOpen = _openPicker != null;
    setState(() {
      _openPicker = null;
      _currentTimeSlots.add(_withNewId(TimeSlot.empty()));
    });
    // picker가 열려있었다면 닫힘 애니메이션(300ms) 완료 후 스크롤
    if (pickerWasOpen) {
      Future.delayed(const Duration(milliseconds: 320), () {
        if (mounted) _scrollAfterBuild();
      });
    } else {
      _scrollAfterBuild();
    }
  }

  void _copyLocalTimeSlot(int index) {
    FocusScope.of(context).unfocus();
    final pickerWasOpen = _openPicker != null;
    setState(() {
      _openPicker = null;
      final copiedSlot = _currentTimeSlots[index].slot.copyWith();
      _currentTimeSlots.insert(index + 1, _withNewId(copiedSlot));
    });
    if (pickerWasOpen) {
      Future.delayed(const Duration(milliseconds: 320), () {
        if (mounted) _scrollAfterBuild(toBottom: false);
      });
    } else {
      _scrollAfterBuild(toBottom: false);
    }
  }

  void _removeLocalTimeSlot(int index) {
    FocusScope.of(context).unfocus();
    setState(() {
      _openPicker = null;
      if (_currentTimeSlots.length > 1) {
        _currentTimeSlots.removeAt(index);
      } else {
        // 새 id를 줘야 입력란의 이전 요금도 지워진다
        _currentTimeSlots[index] = _withNewId(TimeSlot.empty());
      }
    });
  }

  void _updateLocalTimeSlot(int index, TimeSlot newSlot) {
    setState(() {
      _currentTimeSlots[index] = (
        id: _currentTimeSlots[index].id,
        slot: newSlot,
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final args = GoRouterState.of(context).extra as Map<String, dynamic>;
    final Store? storeToEdit = args['store'] as Store?;
    final int spaceIndex = args['spaceIndex'] as int;
    final int groupIndex = args['groupIndex'] as int;

    final List<SpaceOption> spaceOptions;
    final StoreFormControllerable notifier;

    if (storeToEdit != null) {
      spaceOptions = ref.watch(
        storeUpdateControllerProvider(storeToEdit)
            .select((s) => s.spaceOptions),
      );
      notifier = ref.read(storeUpdateControllerProvider(storeToEdit).notifier);
    } else {
      spaceOptions = ref.watch(
        storeCreationControllerProvider.select((s) => s.spaceOptions),
      );
      notifier = ref.read(storeCreationControllerProvider.notifier);
    }

    if (spaceIndex >= spaceOptions.length ||
        groupIndex >= spaceOptions[spaceIndex].priceSetting.dayGroups.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showCustomAlertDialog(
          context: context,
          title: '에러가 발생했습니다',
          content: '데이터를 찾을 수 없습니다. (Index Error)',
          showCancel: false,
          onConfirmAfterPop: () => context.pop(),
        );
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator.adaptive()),
      );
    }

    final currentDayGroup =
        spaceOptions[spaceIndex].priceSetting.dayGroups[groupIndex];
    _initializeData(currentDayGroup);

    final canSave =
        _isHeadcountValid && _currentTimeSlots.every((e) => e.slot.hasPrice);

    void onSave() {
      final timeSlots = _currentTimeSlots.map((e) => e.slot).toList();

      // 시작이 끝보다 앞서지 않는 시간대 검증. 겹침 검사로는 걸리지 않는다
      for (final slot in timeSlots) {
        if (slot.hasValidRange) continue;
        showCustomAlertDialog(
          context: context,
          title: '기준 시간 오류',
          content:
              '${slot.startTime.formattedTime} ~ ${slot.endTime.formattedTime}의 끝 시간을 시작 시간보다 늦게 설정해 주세요',
          showCancel: false,
        );
        return;
      }

      // 시간 중복 검증
      for (int i = 0; i < timeSlots.length; i++) {
        for (int j = i + 1; j < timeSlots.length; j++) {
          final a = timeSlots[i];
          final b = timeSlots[j];

          // isAllDay == true인 슬롯은 다른 모든 슬롯과 중복
          final overlapStart = max(a.effectiveStart, b.effectiveStart);
          final overlapEnd = min(a.effectiveEnd, b.effectiveEnd);

          if (overlapStart < overlapEnd) {
            showCustomAlertDialog(
              context: context,
              title: '기준 시간 중복',
              content:
                  '${overlapStart.formattedTime} ~ ${overlapEnd.formattedTime}까지의 기준 시간이 중복됩니다',
              showCancel: false,
            );
            return;
          }
        }
      }

      final finalDayGroup = currentDayGroup.copyWith(
        headcountRule: _currentHeadcountRule,
        timeSlots: timeSlots,
      );

      notifier.setDayGroup(spaceIndex, groupIndex, finalDayGroup);
      context.pop();
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (context.mounted && context.canPop()) {
          context.pop();
        }
      },

      child: Scaffold(
        appBar: CustomAppBar(
          title: currentDayGroup.formattedDays,
          actions: [
            AppBarActionButton(label: '완료', onPressed: canSave ? onSave : null),
          ],
        ),
        body: Scrollbar(
          controller: _scrollController,
          child: SingleChildScrollView(
            controller: _scrollController,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: SafeAreaWithPadding(
              child: Column(
                spacing: 20,
                children: [
                  HeadcountInputForm(
                    initialRule: _currentHeadcountRule,
                    onChanged: (updatedRule, isValid) {
                      setState(() {
                        _currentHeadcountRule = updatedRule;
                        _isHeadcountValid = isValid;
                      });
                    },
                  ),

                  ..._currentTimeSlots.asMap().entries.map((entry) {
                    final int slotIndex = entry.key;
                    final (:id, slot: timeSlot) = entry.value;

                    final bool showAdd = _currentTimeSlots.length < 23;

                    return TimeSlotInputForm(
                      key: ValueKey(id),
                      index: slotIndex,
                      timeSlot: timeSlot,
                      showAdd: showAdd,
                      showDelete: true,
                      startPickerOpen:
                          _openPicker?.slotIndex == slotIndex &&
                          _openPicker?.isStart == true,
                      endPickerOpen:
                          _openPicker?.slotIndex == slotIndex &&
                          _openPicker?.isStart == false,
                      onAdd: _addLocalTimeSlot,
                      onCopy: () => _copyLocalTimeSlot(slotIndex),
                      onDelete: () => _removeLocalTimeSlot(slotIndex),
                      onChanged: (updatedSlot) {
                        _updateLocalTimeSlot(slotIndex, updatedSlot);
                      },
                      onPickerToggled: ({required bool isStart}) {
                        _togglePicker(slotIndex, isStart: isStart);
                      },
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
