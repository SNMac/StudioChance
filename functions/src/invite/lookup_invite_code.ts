import { getFirestore, Timestamp } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions/v2';
import { HttpsError, onCall } from 'firebase-functions/v2/https';

import { findStoreByInviteCode } from './find_store_by_invite_code.js';
import {
  adminUidOf,
  evaluateInviteStore,
  isValidInviteCode,
} from './invite_code.js';
import { type AttemptRecord, expiresAtOf, nextAttemptState } from './rate_limit.js';

/**
 * 조회 실패 사유. 앱의 `inviteLookupFailureOf`(store_data_source.dart)가 해석하는 값과 같아야 한다
 * (계약 테스트 `contract/shared_constants.test.ts`가 검사한다).
 */
export const INVITE_LOOKUP_FAILURE_REASONS = [
  'invalidCode',
  'notFound',
  'expired',
  'rateLimited',
] as const;

type FailureReason = (typeof INVITE_LOOKUP_FAILURE_REASONS)[number];

type LookupResult =
  | {
      ok: true;
      store: {
        storeId: string;
        storeName: string;
        address: string;
        addressDetail: string;
        adminName: string;
      };
    }
  | { ok: false; reason: FailureReason };

/**
 * 초대 코드로 가입 전 화면이 표시할 최소 정보만 조회한다 (D11).
 *
 * stores read를 멤버 전용으로 조인 뒤(firestore.rules), 아직 멤버가 아닌
 * 사용자가 넘어야 하는 유일한 경계가 이 함수다. 계좌 정보·memberById·
 * waitingMemberById·inviteInfo는 절대 응답에 넣지 않는다.
 */
export const lookupInviteCode = onCall<{ code?: unknown }, Promise<LookupResult>>(
  {
    region: 'asia-northeast3',
    enforceAppCheck: true,
  },
  async (request) => {
    const uid = request.auth?.uid;
    if (!uid) {
      throw new HttpsError('unauthenticated', '로그인이 필요합니다.');
    }

    const db = getFirestore();
    const now = new Date();

    // 브루트포스 제한: 실패한 시도만 센다. 정상 사용자는 오타 몇 번이면 끝나므로
    // 한도에 닿지 않는다. 카운터는 Rules를 정의하지 않아 클라이언트가 볼 수 없다.
    // 조회에 성공해도 카운터를 지우지 않는다 — 지우면 자기 점포 코드를 한 번 조회해
    // 카운터를 리셋하는 식으로 한도를 우회할 수 있다.
    const attemptRef = db.doc(`inviteLookupAttempts/${uid}`);
    const attemptSnap = await attemptRef.get();
    const stored = attemptSnap.data();
    // 기대한 타입이 아니면(수동 조작·손상 등) 기록이 없는 것으로 취급한다.
    // 그렇지 않으면 캐스팅이 이후 write에서 throw해 해당 사용자가
    // 초대 코드 조회를 영구히 못 하게 되는 조용한 고장으로 이어진다.
    const record: AttemptRecord | null =
      typeof stored?.count === 'number' && stored.windowStartAt instanceof Timestamp
        ? { count: stored.count, windowStartAt: stored.windowStartAt.toDate() }
        : null;
    const { blocked, next } = nextAttemptState(record, now);
    if (blocked) {
      logger.warn('초대 코드 조회 시도 한도 초과', { uid });
      return { ok: false, reason: 'rateLimited' };
    }

    const recordFailure = async (reason: FailureReason): Promise<LookupResult> => {
      await attemptRef.set({
        count: next.count,
        windowStartAt: Timestamp.fromDate(next.windowStartAt),
        expiresAt: Timestamp.fromDate(expiresAtOf(next)),
      });
      return { ok: false, reason };
    };

    const code = request.data?.code;
    if (!isValidInviteCode(code)) {
      return recordFailure('invalidCode');
    }

    const storeDoc = await findStoreByInviteCode(db, code);
    if (!storeDoc) {
      return recordFailure('notFound');
    }

    const store = storeDoc.data();

    const createdAt = store.inviteInfo?.createdAt as Timestamp | undefined;
    const evaluation = evaluateInviteStore({
      deletedAt: store.deletedAt,
      inviteCreatedAt: createdAt ? createdAt.toDate() : null,
      now,
    });
    if (!evaluation.ok) {
      if (!store.deletedAt && !createdAt) {
        // 코드가 있는데 발급 시각이 없는 문서 — 만료 판정이 불가능하므로 없는 것으로 본다
        logger.warn('inviteInfo.createdAt이 없는 점포', { storeId: storeDoc.id });
      }
      return recordFailure(evaluation.reason);
    }

    return {
      ok: true,
      store: {
        storeId: storeDoc.id,
        storeName: (store.name as string | undefined) ?? '',
        address: (store.address as string | undefined) ?? '',
        addressDetail: (store.addressDetail as string | undefined) ?? '',
        adminName: await resolveAdminName(store.memberById),
      },
    };
  },
);

/**
 * 대표 관리자의 닉네임. 찾지 못하면 빈 문자열을 반환한다.
 *
 * 소셜 계정 이름은 본인만 읽는 정보라 쓰지 않는다 (ADR-0009).
 *
 * users 문서 조회 실패는 표시용 필드 하나 때문에 조회 전체를 죽이지 않도록
 * 흡수하고 빈 문자열로 대체한다.
 */
async function resolveAdminName(memberById: unknown): Promise<string> {
  const adminUid = adminUidOf(memberById);
  if (!adminUid) return '';

  try {
    const adminDoc = await getFirestore().doc(`users/${adminUid}`).get();
    return (adminDoc.get('nickname') as string | null | undefined) ?? '';
  } catch (error) {
    logger.warn('관리자 표시 이름 조회 실패', { adminUid, error: String(error) });
    return '';
  }
}
