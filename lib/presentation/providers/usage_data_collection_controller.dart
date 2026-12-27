import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

part 'usage_data_collection_controller.g.dart';

/// 이 기기의 사용 데이터 수집을 로그인한 계정의 동의에 맞춘다 (ADR-0010).
/// 로그아웃하면 끈다. `MyApp`이 앱 생명주기 동안 유지한다
@Riverpod(keepAlive: true)
class UsageDataCollectionController extends _$UsageDataCollectionController {
  @override
  Future<void> build() async {
    try {
      // uid도 함께 본다. 가입 중에 한 동의는 여기 사용자 정보에 아직 없어서, 동의 여부만 보면
      // 그 상태로 로그아웃했을 때 바뀐 것이 없다고 보고 수집을 끄지 않는다
      final (:uid, :isAgreed) = await ref.watch(
        currentUserProvider.selectAsync(
          (user) => (
            uid: user?.id,
            isAgreed: user?.hasAgreedTo(ConsentType.usageData) ?? false,
          ),
        ),
      );
      final consentUseCase = ref.read(consentUseCaseProvider);
      await (uid != null && isAgreed
          ? consentUseCase.startUsageDataCollection(uid)
          : consentUseCase.stopUsageDataCollection());
    } catch (e) {
      // 누구인지 모르므로 지난 설정을 그대로 둔다. 로그아웃했다면 그때 이미 껐다
      Logger().w('사용자 정보를 읽지 못해 사용 데이터 수집을 그대로 둠', error: e);
    }
  }
}
