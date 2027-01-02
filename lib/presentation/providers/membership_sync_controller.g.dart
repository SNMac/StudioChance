// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'membership_sync_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 다른 사람이 바꾼 내 점포(가입 승인·거절, 역할 변경, 추방, 점포 삭제 등)를 바로 반영한다.
/// `MyApp`이 앱 생명주기 동안 유지한다
///
/// 사용자 정보와 점포 상세는 한 번 읽고 나면 스스로 갱신되지 않는다. 알림을 받아도 다시 읽지만
/// (`NotificationController`) 스태프와 뷰어 사이의 역할 변경에는 알림이 없고, 알림을 꺼 두었거나
/// 누르지 않고 앱을 열면 알 수 없다. 이 변경들은 모두 내 점포 항목(ADR-0009)을 함께 고치므로
/// 점포 항목만 지켜본다.

@ProviderFor(MembershipSyncController)
final membershipSyncControllerProvider = MembershipSyncControllerProvider._();

/// 다른 사람이 바꾼 내 점포(가입 승인·거절, 역할 변경, 추방, 점포 삭제 등)를 바로 반영한다.
/// `MyApp`이 앱 생명주기 동안 유지한다
///
/// 사용자 정보와 점포 상세는 한 번 읽고 나면 스스로 갱신되지 않는다. 알림을 받아도 다시 읽지만
/// (`NotificationController`) 스태프와 뷰어 사이의 역할 변경에는 알림이 없고, 알림을 꺼 두었거나
/// 누르지 않고 앱을 열면 알 수 없다. 이 변경들은 모두 내 점포 항목(ADR-0009)을 함께 고치므로
/// 점포 항목만 지켜본다.
final class MembershipSyncControllerProvider
    extends $NotifierProvider<MembershipSyncController, void> {
  /// 다른 사람이 바꾼 내 점포(가입 승인·거절, 역할 변경, 추방, 점포 삭제 등)를 바로 반영한다.
  /// `MyApp`이 앱 생명주기 동안 유지한다
  ///
  /// 사용자 정보와 점포 상세는 한 번 읽고 나면 스스로 갱신되지 않는다. 알림을 받아도 다시 읽지만
  /// (`NotificationController`) 스태프와 뷰어 사이의 역할 변경에는 알림이 없고, 알림을 꺼 두었거나
  /// 누르지 않고 앱을 열면 알 수 없다. 이 변경들은 모두 내 점포 항목(ADR-0009)을 함께 고치므로
  /// 점포 항목만 지켜본다.
  MembershipSyncControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'membershipSyncControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$membershipSyncControllerHash();

  @$internal
  @override
  MembershipSyncController create() => MembershipSyncController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$membershipSyncControllerHash() =>
    r'bfe0719d1671c94f1032a92d35dd22cd957d86f5';

/// 다른 사람이 바꾼 내 점포(가입 승인·거절, 역할 변경, 추방, 점포 삭제 등)를 바로 반영한다.
/// `MyApp`이 앱 생명주기 동안 유지한다
///
/// 사용자 정보와 점포 상세는 한 번 읽고 나면 스스로 갱신되지 않는다. 알림을 받아도 다시 읽지만
/// (`NotificationController`) 스태프와 뷰어 사이의 역할 변경에는 알림이 없고, 알림을 꺼 두었거나
/// 누르지 않고 앱을 열면 알 수 없다. 이 변경들은 모두 내 점포 항목(ADR-0009)을 함께 고치므로
/// 점포 항목만 지켜본다.

abstract class _$MembershipSyncController extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
