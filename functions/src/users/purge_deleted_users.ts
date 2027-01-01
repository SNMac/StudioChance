import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions/v2';
import { onSchedule } from 'firebase-functions/v2/scheduler';

import { findUnreferencedDeletedUsers } from './find_unreferenced_deleted_users.js';
import { purgeUnfinishedSignUps } from './purge_unfinished_sign_ups.js';
import { purgeEach, purgeUser } from './purge_user.js';

/**
 * 매주 월요일 04:30 KST에 어디에도 연결되지 않은 삭제된 계정의 문서(ADR-0005)와 가입을 마치지
 * 않은 계정(ADR-0011)을 지운다.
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
    const now = new Date();
    const targets = await findUnreferencedDeletedUsers(db, now);

    const deleted = await purgeEach(targets, (ref) => purgeUser(db, ref));
    logger.info('삭제된 계정 문서 정리 완료', { count: deleted.count });

    const unfinished = await purgeUnfinishedSignUps(db, getAuth(), now);
    logger.info('가입을 마치지 않았거나 삭제 뒤에 남은 계정 정리 완료', {
      count: unfinished.count,
    });

    const errors = [...deleted.errors, ...unfinished.errors];
    if (errors.length === 0) return;
    // 실행 기록에는 AggregateError의 메시지만 남아 원인을 따로 남긴다
    for (const error of errors) logger.error('계정 정리 실패', { error: String(error) });
    throw new AggregateError(errors, `계정 ${errors.length}개를 정리하지 못함`);
  },
);
