import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import { ANALYTICS_INSTANCE_IDS_FIELD } from '../analytics/delete_analytics_data.js';
import { BACKFILL_FIRST_YEAR } from '../holidays/backfill_past_holidays.js';
import { PREDICTED_LAST_YEAR } from '../holidays/sync_holidays.js';
import {
  INVITE_CODE_AVAILABLE_MIN,
  INVITE_CODE_LENGTH,
  INVITE_CODE_PATTERN,
} from '../invite/invite_code.js';
import { INVITE_LOOKUP_FAILURE_REASONS } from '../invite/lookup_invite_code.js';
import { FCM_INSTALLATIONS_COLLECTION } from '../notifications/fcm_installations.js';
import { JOIN_REQUEST_TYPE } from '../notifications/join_request_payload.js';
import { ROLE_DISPLAY_NAMES } from '../notifications/member_role.js';
import {
  ADMIN_DELEGATED_TYPE,
  JOIN_APPROVED_TYPE,
  JOIN_REJECTED_TYPE,
  MEMBER_LEFT_TYPE,
  MEMBER_REMOVED_TYPE,
  STORE_DELETED_TYPE,
  STORE_RESTORED_TYPE,
} from '../notifications/membership_change.js';
import { ANDROID_CHANNEL_ID } from '../notifications/fid_message.js';
import { STORE_IDS_COLLECTION, USER_STORE_INFOS_COLLECTION } from '../stores/cascade_store_delete.js';
import { STORE_SOFT_DELETE_DAYS } from '../stores/store_deletion.js';

/**
 * Functions와 앱이 공유하는 값의 계약 테스트.
 *
 * 값이 어긋나도 오류 없이 알림이 안 뜨거나 만료 판정이 갈라질 뿐이라 테스트로 고정한다.
 * 새 공유 값을 추가하면 양쪽 정의에 이 파일을 가리키는 주석을 달고 여기에 검사를 추가한다.
 * 선언 형식이 바뀌어 값을 찾지 못하면 실패한다 — 검사가 조용히 빠지지 않게 하기 위함이다.
 */

/** 컴파일 결과는 `functions/lib/contract/`에 놓이므로 저장소 루트까지 세 단계 올라간다 */
const REPO_ROOT = join(__dirname, '../../..');

function read(relativePath: string): string {
  return readFileSync(join(REPO_ROOT, relativePath), 'utf8');
}

function capture(source: string, pattern: RegExp, label: string): string {
  const match = source.match(pattern);
  assert.ok(match, `${label}을(를) 찾지 못했다 — 선언 형식이 바뀌었으면 이 테스트도 고친다`);
  return match[1];
}

const notificationConstants = read('lib/constants/notification_constants.dart');

test('알림 data.type 값이 Functions와 앱에서 같다', () => {
  const dartTypes = [
    ...notificationConstants.matchAll(/const String \w+NotificationType = '(\w+)';/g),
  ].map((match) => match[1]);
  assert.ok(dartTypes.length > 0, 'notification_constants.dart에서 NotificationType 상수를 찾지 못했다');

  const functionsTypes = [
    JOIN_REQUEST_TYPE,
    ADMIN_DELEGATED_TYPE,
    MEMBER_LEFT_TYPE,
    MEMBER_REMOVED_TYPE,
    JOIN_APPROVED_TYPE,
    JOIN_REJECTED_TYPE,
    STORE_DELETED_TYPE,
    STORE_RESTORED_TYPE,
  ];

  assert.deepEqual(new Set(dartTypes), new Set(functionsTypes));
});

test('Android 알림 채널 ID가 Functions·앱·AndroidManifest에서 같다', () => {
  const dartChannelId = capture(
    notificationConstants,
    /const String notificationChannelId = '(\w+)';/,
    'notificationChannelId',
  );
  const manifestChannelId = capture(
    read('android/app/src/main/AndroidManifest.xml'),
    /default_notification_channel_id"\s*android:value="(\w+)"/,
    'default_notification_channel_id',
  );

  assert.equal(dartChannelId, ANDROID_CHANNEL_ID);
  assert.equal(manifestChannelId, ANDROID_CHANNEL_ID);
});

test('기기 등록 컬렉션 이름이 Functions·앱·Rules에서 같다', () => {
  const dartCollection = capture(
    read('lib/data/data_sources/user_data_source.dart'),
    /get _fcmInstallations =>\s*_firestore\.collection\('(\w+)'\);/,
    '_fcmInstallations',
  );
  const rulesCollection = capture(
    read('firestore.rules'),
    /match \/(\w+)\/\{fid\}/,
    'firestore.rules의 기기 등록 규칙',
  );

  assert.equal(dartCollection, FCM_INSTALLATIONS_COLLECTION);
  assert.equal(rulesCollection, FCM_INSTALLATIONS_COLLECTION);
});

test('사용자의 점포 항목 컬렉션 이름이 Functions·앱·Rules에서 같다', () => {
  const dartCollection = capture(
    read('lib/constants/data_constants.dart'),
    /const String userStoreInfosCollection = '(\w+)';/,
    'userStoreInfosCollection',
  );

  assert.equal(dartCollection, USER_STORE_INFOS_COLLECTION);
  assert.ok(
    read('firestore.rules').includes(`match /${USER_STORE_INFOS_COLLECTION}/{storeId} {`),
    'firestore.rules에 점포 항목 규칙이 없다',
  );
});

test('점포 ID 표식의 컬렉션 이름이 Functions·앱·Rules에서 같다', () => {
  const dartCollection = capture(
    read('lib/constants/data_constants.dart'),
    /const String storeIdsCollection = '(\w+)';/,
    'storeIdsCollection',
  );
  const rules = read('firestore.rules');

  assert.equal(dartCollection, STORE_IDS_COLLECTION);
  assert.ok(
    rules.includes(`match /${STORE_IDS_COLLECTION}/{storeId} {`),
    'firestore.rules에 표식 규칙이 없다',
  );
  // 점포 생성 규칙이 다른 컬렉션을 보면 표식이 있어도 같은 ID로 다시 만들 수 있다
  assert.equal(
    capture(
      rules,
      /return !exists\(\/databases\/\$\(database\)\/documents\/(\w+)\/\$\(storeId\)\)/,
      'firestore.rules의 점포 생성 규칙이 보는 표식',
    ),
    STORE_IDS_COLLECTION,
  );
});

test('앱 설치 ID 목록 필드 이름이 Functions·앱·Rules에서 같다', () => {
  const dartField = capture(
    read('lib/data/data_sources/user_data_source.dart'),
    /const String _analyticsInstanceIdsField = '(\w+)';/,
    '_analyticsInstanceIdsField',
  );
  const rulesField = capture(
    read('firestore.rules'),
    /function isValidInstanceIds\(data\) \{\s*return !\('(\w+)' in data\)/,
    'firestore.rules의 앱 설치 ID 목록 규칙',
  );

  assert.equal(dartField, ANALYTICS_INSTANCE_IDS_FIELD);
  assert.equal(rulesField, ANALYTICS_INSTANCE_IDS_FIELD);
});

test('초대 코드 유효 시간이 Functions·앱·Rules에서 같다', () => {
  const dartMinutes = capture(
    read('lib/constants/data_constants.dart'),
    /const int storeInviteCodeAvailableMin = (\d+);/,
    'storeInviteCodeAvailableMin',
  );
  const rulesMinutes = capture(
    read('firestore.rules'),
    /request\.time <= inviteInfo\.createdAt \+ duration\.value\((\d+), 'm'\)/,
    'firestore.rules 초대 코드 유효 시간',
  );

  assert.equal(Number(dartMinutes), INVITE_CODE_AVAILABLE_MIN);
  assert.equal(Number(rulesMinutes), INVITE_CODE_AVAILABLE_MIN);
});

test('초대 코드 길이와 문자 규칙이 Functions와 앱에서 같다', () => {
  const verificationState = read(
    'lib/presentation/commons/invite_code/controllers/states/invite_code_verification_state.dart',
  );
  const dartLength = capture(
    verificationState,
    /if \(text\.length != (\d+)\) return false;/,
    'InviteCodeVerificationState.isValid의 길이',
  );
  const dartCharClass = capture(
    verificationState,
    /RegExp\(r'\^(\[[^\]]+\])\+\$'\)/,
    'InviteCodeVerificationState.isValid의 문자 규칙',
  );
  const dartInputLimit = capture(
    read('lib/presentation/commons/invite_code/screens/invite_code_input_screen.dart'),
    /LengthLimitingTextInputFormatter\((\d+)\)/,
    '초대 코드 입력 화면의 길이 제한',
  );

  assert.equal(Number(dartLength), INVITE_CODE_LENGTH);
  assert.equal(Number(dartInputLimit), INVITE_CODE_LENGTH);
  assert.equal(`^${dartCharClass}{${dartLength}}$`, INVITE_CODE_PATTERN.source);
});

test('닉네임 길이와 문자 규칙이 앱과 Rules에서 같다', () => {
  const dartCharClass = capture(
    read('lib/presentation/commons/nickname_input/controllers/states/nickname_form_state.dart'),
    /RegExp\(r'\^(\[[^\]]+\])\+\$'\)/,
    'NicknameFormState.isValid의 문자 규칙',
  );
  const dartMaxLength = capture(
    read('lib/constants/data_constants.dart'),
    /const int maxNicknameCharCount = (\d+);/,
    'maxNicknameCharCount',
  );
  const rulesPattern = capture(
    read('firestore.rules'),
    /nickname\.matches\('([^']+)'\)/,
    'firestore.rules의 닉네임 규칙',
  );

  assert.equal(rulesPattern, `^${dartCharClass}{1,${dartMaxLength}}$`);
});

test('초대 코드 조회 실패 사유가 Functions와 앱에서 같다', () => {
  const storeDataSource = read('lib/data/data_sources/store_data_source.dart');
  const failureBlock = capture(
    storeDataSource,
    /inviteLookupFailureOf\(String\? reason\) => switch \(reason\) \{([\s\S]*?)\n\};/,
    'inviteLookupFailureOf',
  );
  const dartReasons = [...failureBlock.matchAll(/^\s*'(\w+)' =>/gm)].map((match) => match[1]);
  // 코드가 없는 사유는 예외로 옮기지 않고 호출부가 따로 본다
  const dartNotFoundReason = capture(
    storeDataSource,
    /if \(reason != '(\w+)'\)/,
    'lookupInviteCode의 코드 없음 사유',
  );

  assert.deepEqual(
    new Set([...dartReasons, dartNotFoundReason]),
    new Set(INVITE_LOOKUP_FAILURE_REASONS),
  );
});

test('앱의 달력 범위가 공휴일 달력을 채우는 범위와 같다', () => {
  const dataConstants = read('lib/constants/data_constants.dart');
  const yearOf = (name: string) =>
    Number(capture(dataConstants, new RegExp(`const int ${name} = (\\d+);`), name));

  assert.equal(yearOf('calendarMinYear'), BACKFILL_FIRST_YEAR);
  assert.equal(yearOf('calendarMaxYear'), PREDICTED_LAST_YEAR);
});

test('멤버 역할 값과 표시 이름이 Functions와 앱에서 같다', () => {
  const userRole = read('lib/common/enums/user_role.dart');
  const jsonValueByEnumName = new Map(
    [...userRole.matchAll(/^\s+(\w+)\('(\w+)'\)[,;]/gm)].map((match) => [match[1], match[2]]),
  );
  const displayNameBlock = capture(
    userRole,
    /get displayName => switch \(this\) \{([\s\S]*?)\};/,
    'UserRole.displayName',
  );
  const dartDisplayNames = Object.fromEntries(
    [...displayNameBlock.matchAll(/UserRole\.(\w+) => '([^']+)'/g)]
      .map(([, enumName, displayName]) => [jsonValueByEnumName.get(enumName), displayName])
      // 'NONE'은 점포 멤버 역할로 저장되지 않으므로 Functions가 다루지 않는다
      .filter(([jsonValue]) => jsonValue !== 'NONE'),
  );

  assert.deepEqual(dartDisplayNames, ROLE_DISPLAY_NAMES);
});

test('삭제 예정 기간이 Functions·앱·Rules에서 같다', () => {
  const dartDays = capture(
    read('lib/constants/data_constants.dart'),
    /const int storeSoftDeleteDays = (\d+);/,
    'storeSoftDeleteDays',
  );
  const rulesDays = capture(
    read('firestore.rules'),
    /request\.time < resource\.data\.deletedAt \+ duration\.value\((\d+), 'd'\)/,
    'firestore.rules 복구 기한',
  );

  assert.equal(Number(dartDays), STORE_SOFT_DELETE_DAYS);
  assert.equal(Number(rulesDays), STORE_SOFT_DELETE_DAYS);
});

test('점포 삭제의 만료 시각 허용 범위가 앱이 쓰는 값과 맞는다', () => {
  // 앱은 기기 시각 + (기간 + 여유)일을 쓰고, Rules는 서버 시각 + 기간일부터
  // + (기간 + 여유 × 2)일까지 받는다. 그래야 기기 시계가 여유만큼 틀려도 통과한다
  const bufferDays = Number(
    capture(
      read('lib/constants/data_constants.dart'),
      /const int storeDeletionExpiryBufferDays = (\d+);/,
      'storeDeletionExpiryBufferDays',
    ),
  );
  const rules = read('firestore.rules');
  const lowerDays = capture(
    rules,
    /expiresAt >= request\.time \+ duration\.value\((\d+), 'd'\)/,
    'firestore.rules expiresAt 하한',
  );
  const upperDays = capture(
    rules,
    /expiresAt <= request\.time \+ duration\.value\((\d+), 'd'\)/,
    'firestore.rules expiresAt 상한',
  );

  assert.equal(Number(lowerDays), STORE_SOFT_DELETE_DAYS);
  assert.equal(Number(upperDays), STORE_SOFT_DELETE_DAYS + bufferDays * 2);
});
