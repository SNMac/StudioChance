import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:studio_chance/presentation/commons/nickname_input/screens/nickname_save_screen.dart';
import 'package:studio_chance/presentation/commons/widgets/error_dialog.dart';
import 'package:studio_chance/router/router_path.dart';

class OnboardingNicknameScreen extends ConsumerWidget {
  const OnboardingNicknameScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return NicknameSaveScreen(
      title: '닉네임 설정',
      submitLabel: '다음',
      onError: (error) => showErrorDetailDialog(context, error),
      onSaved: () => context.push('$onboardingPath/${SCRoute.role.path}'),
    );
  }
}
