/// 메모 최대 글자 수
const int maxMemoCharCount = 500;

/// 점포 이름·점포 별명 최대 글자 수
const int maxStoreNameCharCount = 15;

/// 공간 이름 최대 글자 수
const int maxSpaceNameCharCount = 20;

/// 닉네임 최대 글자 수
/// - firestore.rules의 `isValidNickname()`과 같아야 한다
///   (계약 테스트 `functions/src/contract/shared_constants.test.ts`가 검사한다)
const int maxNicknameCharCount = 10;

/// 입금 안내문과 확정 안내문에 점포가 직접 써넣는 내용의 최대 글자 수 (안내문마다)
const int maxGuideNotesCharCount = 3000;

/// 점포 초대 코드 유효 시간(분 단위)
/// - Cloud Functions의 `INVITE_CODE_AVAILABLE_MIN`, firestore.rules의 `hasValidInviteCode()`와
///   같아야 한다 (계약 테스트 `functions/src/contract/shared_constants.test.ts`가 검사한다)
const int storeInviteCodeAvailableMin = 15;

/// 삭제 예정 점포로 남는 기간(일 단위). 이 안에 관리자가 점포 복구를 할 수 있다 (ADR-0007)
/// - 기한은 서버 시각인 `deletedAt`에 이 기간을 더한 시각이다
/// - Cloud Functions의 `STORE_SOFT_DELETE_DAYS`, firestore.rules의 복구 기한과 같아야 한다
///   (계약 테스트 `functions/src/contract/shared_constants.test.ts`가 검사한다)
const int storeSoftDeleteDays = 7;

/// 점포 삭제의 TTL 만료 시각(`expiresAt`) 여유(일 단위)
/// - `expiresAt`은 기기 시각 + ([storeSoftDeleteDays] + 이 값)일로 쓴다. 기기 시계가 조금
///   틀려도 TTL이 화면의 기한보다 먼저 지우지 않게 하려는 것이다
/// - Rules는 서버 시각 + [storeSoftDeleteDays]일부터 + ([storeSoftDeleteDays] + 이 값 × 2)일
///   사이만 받는다. 기기 시계가 이 값보다 틀리면 점포 삭제가 거부되므로 UseCase가 먼저
///   확인한다 (계약 테스트 `functions/src/contract/shared_constants.test.ts`가 검사한다)
const int storeDeletionExpiryBufferDays = 1;

/// 비어있는 값 표시용
const int emptyValue = -1;

/// 하루의 분 수. 시간대는 그날 00:00부터의 분으로 다루므로 하루의 끝(24:00)이기도 하다
const int minutesPerDay = 24 * 60;

/// 캘린더에서 볼 수 있는 첫 해와 마지막 해. 전체 기간 통계도 이 범위의 예약을 집계한다
/// - 공휴일 달력이 있는 범위와 같다. 특일 정보 API가 2004년부터 제공한다
///   (계약 테스트 `functions/src/contract/shared_constants.test.ts`가 검사한다)
const int calendarMinYear = 2004;
const int calendarMaxYear = 2050;

/// 캘린더에서 볼 수 있는 기간의 시작(포함)과 끝(제외)
final DateTime calendarStart = DateTime(calendarMinYear);
final DateTime calendarEnd = DateTime(calendarMaxYear + 1);

/// 캘린더에서 볼 수 있는 마지막 날
final DateTime calendarLastDay = DateTime(calendarMaxYear, 12, 31);

/// 사용자가 속하거나 가입 신청한 점포 항목: `users/{uid}/storeInfos/{storeId}` (ADR-0009)
/// - Functions의 `USER_STORE_INFOS_COLLECTION`·firestore.rules와 같아야 한다
///   (계약 테스트 `functions/src/contract/shared_constants.test.ts`가 검사한다)
/// - `stores`로 짓지 않는다. TTL 정책(`stores.expiresAt`)이 컬렉션 그룹 단위라 이 문서까지 범위에 든다
const String userStoreInfosCollection = 'storeInfos';

/// 쓰이고 있거나 아직 정리되지 않은 점포 ID의 표식: `storeIds/{storeId}` = 빈 문서 (ADR-0013)
/// - Functions의 `STORE_IDS_COLLECTION`·firestore.rules와 같아야 한다
///   (계약 테스트 `functions/src/contract/shared_constants.test.ts`가 검사한다)
const String storeIdsCollection = 'storeIds';
