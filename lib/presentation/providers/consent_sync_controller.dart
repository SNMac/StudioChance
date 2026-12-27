import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:studio_chance/common/enums/consent_type.dart';
import 'package:studio_chance/domain/entities/account_consent.dart';
import 'package:studio_chance/domain/use_cases/consent_use_case_provider.dart';
import 'package:studio_chance/presentation/providers/app_auth_controller.dart';

part 'consent_sync_controller.g.dart';

/// 구독이 끊겼을 때 다시 지켜보기까지 기다리는 시간
const _resubscribeDelay = Duration(seconds: 30);

/// 다른 기기에서 바꾼 동의를 이 기기에도 바로 반영한다 (ADR-0010).
/// `MyApp`이 앱 생명주기 동안 유지한다
///
/// 앱은 사용자 정보를 다시 읽을 때만 동의를 알게 되므로, 지켜보지 않으면 다른 기기에서
/// 철회해도 켜져 있던 이 기기는 이전 동의대로 모으고 보낸다.
@Riverpod(keepAlive: true)
class ConsentSyncController extends _$ConsentSyncController {
  final _logger = Logger();

  @override
  void build() {
    // 가입 중에는 지켜보지 않는다. 이 기기에서 한 동의로 사용자 정보를 다시 읽으면
    // 가입 화면을 건너뛸 수 있다 (`ConsentController.saveDuringSignUp`)
    final uid = ref.watch(
      currentUserProvider.select((state) {
        final user = state.value;
        return user == null || user.isNewUser ? null : user.id;
      }),
    );
    if (uid == null) return;

    Timer? resubscribeTimer;
    final subscription = ref
        .watch(consentUseCaseProvider)
        .watchAccountConsent(uid)
        .listen(
          (consent) => _apply(uid, consent),
          // 오류가 나면 Firestore는 더 보내지 않으므로 다시 구독한다. 로그아웃하면서 난 권한 오류라면
          // 기다리는 사이 uid가 바뀌어 타이머가 취소된다
          onError: (Object e) {
            _logger.w('계정의 동의를 지켜보지 못해 다시 시도함', error: e);
            resubscribeTimer?.cancel();
            resubscribeTimer = Timer(_resubscribeDelay, ref.invalidateSelf);
          },
        );
    ref.onDispose(() {
      resubscribeTimer?.cancel();
      subscription.cancel();
    });
  }

  void _apply(String uid, AccountConsent? consent) {
    // 계정을 삭제했다. 사용자 정보를 다시 읽으면 새 사용자로 보고 문서를 다시 만드므로 수집만 끈다
    if (consent == null) {
      unawaited(ref.read(consentUseCaseProvider).stopUsageDataCollection());
      return;
    }

    if (consent.hasAgreedTo(ConsentType.usageData)) {
      unawaited(
        ref
            .read(consentUseCaseProvider)
            .restoreAnalyticsInstance(
              uid,
              savedInstanceIds: consent.analyticsInstanceIds,
            ),
      );
    }

    final current = ref.read(currentUserProvider).value?.agreedNoticeVersions;
    if (mapEquals(consent.agreedNoticeVersions, current)) return;
    ref.invalidate(currentUserProvider);
  }
}
