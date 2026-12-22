import { type DocumentReference, type Firestore, getFirestore } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions/v2';
import { onSchedule } from 'firebase-functions/v2/scheduler';

import { deleteFcmInstallations, findFidsOf } from '../notifications/fcm_installations.js';
import { findUnreferencedDeletedUsers } from './find_unreferenced_deleted_users.js';

/**
 * 사용자 문서와 남아 있는 기기 등록을 지운다.
 *
 * 기기 등록은 계정 삭제가 이미 지우지만, 그 직후 다른 기기의 아직 끊기지 않은 세션이
 * 다시 만들 수 있다. 삭제된 계정에는 알림을 보내지 않아 발송 실패로도 정리되지 않는다.
 * 중간에 실패해도 다음 주에 다시 고르도록 사용자 문서를 마지막에 지운다.
 */
export async function purgeUser(db: Firestore, ref: DocumentReference): Promise<void> {
  await deleteFcmInstallations(db, await findFidsOf(db, [ref.id]));
  await db.recursiveDelete(ref);
}

/**
 * 매주 월요일 04:30 KST에 어디에도 연결되지 않은 삭제된 계정의 문서를 지운다 (ADR-0005).
 *
 * 삭제된 계정의 문서는 남은 예약에 작성자 닉네임을 보여 주려고 남긴 것이라, 작성한 예약이
 * 모두 사라지면 남길 이유가 없다. 삭제한 지 얼마 안 된 계정은 건너뛴다(PURGE_GRACE_DAYS).
 */
export const purgeDeletedUsers = onSchedule(
  {
    schedule: '30 4 * * 1',
    timeZone: 'Asia/Seoul',
    region: 'asia-northeast3',
    timeoutSeconds: 540,
  },
  async () => {
    const db = getFirestore();
    const targets = await findUnreferencedDeletedUsers(db, new Date());

    for (const ref of targets) {
      await purgeUser(db, ref);
    }
    logger.info('삭제된 계정 문서 정리 완료', { count: targets.length });
  },
);
