import 'package:studio_chance/common/exceptions/app_exception.dart';

/// 사용자(DB) 관련 최상위 예외
sealed class UserException extends AppException {
  UserException(super.message, {super.code});

  @override
  String get title => switch (this) {
    // 1. 권한/보안
    UserPermissionDeniedException() => '권한이 없습니다',

    // 2. 데이터 존재 여부
    UserNotFoundException() => '사용자를 찾을 수 없습니다',
    UserAlreadyExistsException() => '이미 등록된 사용자입니다',
    UserAccountDeletedException() => '삭제된 계정입니다',

    // 3. 네트워크/환경/리소스
    UserNetworkException() => '네트워크 에러가 발생했습니다',
    UserResourceExhaustedException() => '요청 한도가 초과되었습니다',

    // 4. 데이터 충돌/처리 실패/취소
    UserTransactionException() => '처리에 실패했습니다',
    UserCancelledException() => '작업이 취소되었습니다',

    // 5. 앱 버전/파싱 문제
    UserDataParsingException() => '데이터 형식이 일치하지 않습니다',

    // 6. 유효성 검사 / 알 수 없는 에러
    UserValidationException() || UserUnknownException() => '에러가 발생했습니다',
  };

  @override
  String get content => switch (this) {
    // 1. 권한 부족
    UserPermissionDeniedException() =>
      '이 작업을 수행할 권한이 없습니다.\n문제가 지속되면 개발자에게 문의해 주세요.',

    // 2. 데이터 상태 (없음 / 이미 있음)
    UserNotFoundException() => '이미 삭제되었거나 존재하지 않는 사용자입니다.',
    UserAlreadyExistsException() => '이미 서버에 등록된 사용자입니다.',
    UserAccountDeletedException() => '이 계정은 삭제되었습니다.\n다시 로그인해 주세요.',

    // 3. 네트워크 및 리소스 이슈
    UserNetworkException() => '인터넷 연결 상태를 확인해 주세요.',
    UserResourceExhaustedException() =>
      '잠시 후 다시 시도해 주세요.\n문제가 지속되면 개발자에게 문의해 주세요.',

    // 4. 처리 과정 (충돌 / 취소)
    UserTransactionException() => '일시적인 충돌이 발생했습니다.\n잠시 후 다시 시도해 주세요.',
    UserCancelledException() => '작업이 중단되었습니다.',

    // 5. 파싱 에러 (업데이트 유도)
    UserDataParsingException() =>
      '스토어에서 최신 버전으로 업데이트해 주세요.\n문제가 지속되면 개발자에게 문의해 주세요.',

    // 6. 유효성 검사 / 알 수 없는 에러
    UserValidationException() ||
    UserUnknownException() => '일시적인 에러가 발생했습니다.\n잠시 후 다시 시도해 주세요.',
  };

  @override
  bool get isSilentable => switch (this) {
    // Firestore 작업 취소(cancelled)는 에러 메시지를 띄우지 않음
    UserCancelledException() => true,
    UserPermissionDeniedException() ||
    UserNotFoundException() ||
    UserAlreadyExistsException() ||
    UserAccountDeletedException() ||
    UserNetworkException() ||
    UserResourceExhaustedException() ||
    UserTransactionException() ||
    UserDataParsingException() ||
    UserValidationException() ||
    UserUnknownException() => false,
  };
}

// -----------------------------------------------------------------------------
// Exception classes
// -----------------------------------------------------------------------------

/// 데이터에 접근할 권한이 없을 때 발생하는 예외
///
/// Firestore Security Rules에 위배되거나, 인증되지 않은 사용자(`unauthenticated`)가
/// 보호된 데이터에 접근하려 할 때 발생합니다.
/// Firebase Code: `permission-denied`, `unauthenticated`
class UserPermissionDeniedException extends UserException {
  UserPermissionDeniedException({required String message, String? code})
    : super(message, code: code);
}

/// 요청한 문서(Document)를 찾을 수 없을 때 발생하는 예외
///
/// 이미 삭제된 데이터에 접근하거나, 잘못된 경로(ID)로 업데이트/삭제를 시도할 때 발생합니다.
/// Firebase Code: `not-found`
class UserNotFoundException extends UserException {
  UserNotFoundException({required String message, String? code})
    : super(message, code: code);
}

/// 네트워크 연결이 불안정하거나 끊겼을 때 발생하는 예외
///
/// 오프라인 상태이거나, 요청 시간이 초과(`deadline-exceeded`)되었을 때 발생합니다.
/// Firebase Code: `unavailable`, `deadline-exceeded`, `network-request-failed`
class UserNetworkException extends UserException {
  UserNetworkException({required String message, String? code})
    : super(message, code: code);
}

/// 트랜잭션 처리 중 충돌이 발생했을 때 예외
///
/// 동시에 여러 기기에서 같은 데이터를 수정하여 경합(Contention)이 발생했거나,
/// 트랜잭션 전제 조건이 실패했을 때 발생합니다.
/// Firebase Code: `aborted`, `failed-precondition`
class UserTransactionException extends UserException {
  UserTransactionException({required String message, String? code})
    : super(message, code: code);
}

/// DB 데이터와 앱의 모델(Model) 구조가 일치하지 않을 때 발생하는 예외
///
/// 주로 DB 스키마는 변경되었으나 앱이 구버전일 때 `fromJson` 과정에서 발생합니다.
/// Firebase Code: 없음 (Dart 내부 `TypeError`, `FormatException`)
class UserDataParsingException extends UserException {
  UserDataParsingException({required String message, String? code})
    : super(message, code: code);
}

/// 알 수 없는 에러가 발생했을 때 사용하는 예외
///
/// 정의되지 않은 에러 코드나 시스템 내부 에러(`internal`) 등을 포괄합니다.
class UserUnknownException extends UserException {
  UserUnknownException({required String message, String? code})
    : super(message, code: code);
}

/// 이미 존재하는 데이터를 생성하려 할 때 발생하는 예외
///
/// 고유해야 하는 ID로 문서를 생성하려는데 이미 해당 문서가 있을 때 발생합니다.
/// Firebase Code: `already-exists`
class UserAlreadyExistsException extends UserException {
  UserAlreadyExistsException({required String message, String? code})
    : super(message, code: code);
}

/// 삭제된 계정의 사용자 문서를 만났을 때 발생하는 예외 (앱이 판단한다)
///
/// 사용자 문서에 삭제 시각이 있으면 난다. 다른 기기에서 계정을 삭제했거나, 계정 삭제가 로그인 정보를
/// 지우기 전에 멈춘 상태다 (ADR-0005).
class UserAccountDeletedException extends UserException {
  UserAccountDeletedException({String message = 'Account deleted'})
    : super(message);
}

/// 요청 한도(Quota)를 초과하거나 리소스가 부족할 때 발생하는 예외
///
/// Firestore 무료 사용량을 초과했거나, 단일 문서 크기 제한(1MB)을 넘었을 때 발생합니다.
/// Firebase Code: `resource-exhausted`
class UserResourceExhaustedException extends UserException {
  UserResourceExhaustedException({required String message, String? code})
    : super(message, code: code);
}

/// 작업이 취소되었을 때 발생하는 예외
///
/// 사용자가 로딩 중 취소하거나, 시스템에 의해 작업이 중단된 경우입니다.
/// Firebase Code: `cancelled`
class UserCancelledException extends UserException {
  UserCancelledException({String message = 'Operation cancelled', String? code})
    : super(message, code: code);
}

/// 사용자 정보 등록, 수정 시 형식에 맞지 않는 데이터가 있을 때 발생하는 예외
class UserValidationException extends UserException {
  UserValidationException({required String message, String? code})
    : super(message, code: code);
}
