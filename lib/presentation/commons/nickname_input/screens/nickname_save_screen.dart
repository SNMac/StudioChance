import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:studio_chance/presentation/commons/extensions/context_route.dart';
import 'package:studio_chance/presentation/commons/nickname_input/screens/nickname_form_screen.dart';
import 'package:studio_chance/presentation/onboarding/controllers/onboarding_nickname_controller.dart';

/// 닉네임을 저장하는 화면. 온보딩과 마이페이지가 공유한다.
///
/// 저장은 [OnboardingNicknameController]가 맡고, 저장 중 표시와 결과 처리는 여기 한 곳에 둔다.
class NicknameSaveScreen extends ConsumerWidget {
  const NicknameSaveScreen({
    super.key,
    required this.title,
    this.submitLabel = '완료',
    this.initialNickname,
    this.refreshCurrentUser = false,
    this.onError,
    required this.onSaved,
  });

  final String title;
  final String submitLabel;
  final String? initialNickname;

  /// [OnboardingNicknameController.saveNicknameToRemote] 참고
  final bool refreshCurrentUser;

  /// 저장에 실패했을 때 사용자에게 알린다. 뒤에 있는 화면이 대신 알리면 비워 둔다
  final void Function(Object error)? onError;

  /// 저장에 성공한 뒤 실행한다 (화면 이동 등). 저장하는 동안 화면을 떠났으면 실행하지 않는다
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(onboardingNicknameControllerProvider, (_, next) {
      next.whenOrNull(error: (error, _) => onError?.call(error));
    });

    final isSaving = ref.watch(
      onboardingNicknameControllerProvider.select((s) => s.isLoading),
    );

    return NicknameFormScreen(
      title: title,
      submitLabel: submitLabel,
      initialNickname: initialNickname,
      isSaving: isSaving,
      onComplete: (nickname) async {
        final isSaved = await ref
            .read(onboardingNicknameControllerProvider.notifier)
            .saveNicknameToRemote(
              nickname,
              refreshCurrentUser: refreshCurrentUser,
            );
        if (isSaved && context.mounted && context.isCurrentScreen) onSaved();
      },
    );
  }
}
