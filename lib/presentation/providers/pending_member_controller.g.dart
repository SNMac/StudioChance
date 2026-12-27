// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pending_member_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 승인 대기 멤버의 승인·거절 액션을 UseCase에 위임한다.
///
/// 위젯이 `*_use_case_provider.dart`를 직접 읽지 않도록 하기 위한 계층이다.
/// (CLAUDE.md "Presentation → Domain 접근 규칙")
///
/// 신청자마다 따로 두어 여러 신청을 동시에 처리한다. 같은 신청의 중복 처리만 막는다.

@ProviderFor(PendingMemberController)
final pendingMemberControllerProvider = PendingMemberControllerFamily._();

/// 승인 대기 멤버의 승인·거절 액션을 UseCase에 위임한다.
///
/// 위젯이 `*_use_case_provider.dart`를 직접 읽지 않도록 하기 위한 계층이다.
/// (CLAUDE.md "Presentation → Domain 접근 규칙")
///
/// 신청자마다 따로 두어 여러 신청을 동시에 처리한다. 같은 신청의 중복 처리만 막는다.
final class PendingMemberControllerProvider
    extends $AsyncNotifierProvider<PendingMemberController, void> {
  /// 승인 대기 멤버의 승인·거절 액션을 UseCase에 위임한다.
  ///
  /// 위젯이 `*_use_case_provider.dart`를 직접 읽지 않도록 하기 위한 계층이다.
  /// (CLAUDE.md "Presentation → Domain 접근 규칙")
  ///
  /// 신청자마다 따로 두어 여러 신청을 동시에 처리한다. 같은 신청의 중복 처리만 막는다.
  PendingMemberControllerProvider._({
    required PendingMemberControllerFamily super.from,
    required (String, String) super.argument,
  }) : super(
         retry: null,
         name: r'pendingMemberControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$pendingMemberControllerHash();

  @override
  String toString() {
    return r'pendingMemberControllerProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  PendingMemberController create() => PendingMemberController();

  @override
  bool operator ==(Object other) {
    return other is PendingMemberControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$pendingMemberControllerHash() =>
    r'f2361f87e23233135053e004c8e090d6680ec9e3';

/// 승인 대기 멤버의 승인·거절 액션을 UseCase에 위임한다.
///
/// 위젯이 `*_use_case_provider.dart`를 직접 읽지 않도록 하기 위한 계층이다.
/// (CLAUDE.md "Presentation → Domain 접근 규칙")
///
/// 신청자마다 따로 두어 여러 신청을 동시에 처리한다. 같은 신청의 중복 처리만 막는다.

final class PendingMemberControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          PendingMemberController,
          AsyncValue<void>,
          void,
          FutureOr<void>,
          (String, String)
        > {
  PendingMemberControllerFamily._()
    : super(
        retry: null,
        name: r'pendingMemberControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 승인 대기 멤버의 승인·거절 액션을 UseCase에 위임한다.
  ///
  /// 위젯이 `*_use_case_provider.dart`를 직접 읽지 않도록 하기 위한 계층이다.
  /// (CLAUDE.md "Presentation → Domain 접근 규칙")
  ///
  /// 신청자마다 따로 두어 여러 신청을 동시에 처리한다. 같은 신청의 중복 처리만 막는다.

  PendingMemberControllerProvider call(String storeId, String uid) =>
      PendingMemberControllerProvider._(argument: (storeId, uid), from: this);

  @override
  String toString() => r'pendingMemberControllerProvider';
}

/// 승인 대기 멤버의 승인·거절 액션을 UseCase에 위임한다.
///
/// 위젯이 `*_use_case_provider.dart`를 직접 읽지 않도록 하기 위한 계층이다.
/// (CLAUDE.md "Presentation → Domain 접근 규칙")
///
/// 신청자마다 따로 두어 여러 신청을 동시에 처리한다. 같은 신청의 중복 처리만 막는다.

abstract class _$PendingMemberController extends $AsyncNotifier<void> {
  late final _$args = ref.$arg as (String, String);
  String get storeId => _$args.$1;
  String get uid => _$args.$2;

  FutureOr<void> build(String storeId, String uid);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}

/// 승인·거절의 마지막 실패.
///
/// [PendingMemberController]가 신청자마다 따로 있어 화면이 한꺼번에 들을 수 없으므로,
/// 실패를 여기로 모아 `MyPageScreen`이 알린다.

@ProviderFor(PendingMemberFailure)
final pendingMemberFailureProvider = PendingMemberFailureProvider._();

/// 승인·거절의 마지막 실패.
///
/// [PendingMemberController]가 신청자마다 따로 있어 화면이 한꺼번에 들을 수 없으므로,
/// 실패를 여기로 모아 `MyPageScreen`이 알린다.
final class PendingMemberFailureProvider
    extends $AsyncNotifierProvider<PendingMemberFailure, void> {
  /// 승인·거절의 마지막 실패.
  ///
  /// [PendingMemberController]가 신청자마다 따로 있어 화면이 한꺼번에 들을 수 없으므로,
  /// 실패를 여기로 모아 `MyPageScreen`이 알린다.
  PendingMemberFailureProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingMemberFailureProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingMemberFailureHash();

  @$internal
  @override
  PendingMemberFailure create() => PendingMemberFailure();
}

String _$pendingMemberFailureHash() =>
    r'001819b889e817aa9380ee56147759efb32eda92';

/// 승인·거절의 마지막 실패.
///
/// [PendingMemberController]가 신청자마다 따로 있어 화면이 한꺼번에 들을 수 없으므로,
/// 실패를 여기로 모아 `MyPageScreen`이 알린다.

abstract class _$PendingMemberFailure extends $AsyncNotifier<void> {
  FutureOr<void> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
