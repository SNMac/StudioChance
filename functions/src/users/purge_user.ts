import { type DocumentReference, type Firestore } from 'firebase-admin/firestore';

import { deleteFcmInstallations, findFidsOf } from '../notifications/fcm_installations.js';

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

/** 지운 계정의 수와, 지우지 못한 계정마다의 오류 */
export type PurgeResult = { count: number; errors: unknown[] };

/**
 * [targets]를 하나씩 [purge]로 지운다. 한 계정이 매주 실패해도 나머지는 기한 안에 지우도록
 * 오류를 모아 돌려준다. [purge]가 false를 돌려주면 지우지 않은 것으로 센다.
 */
export async function purgeEach<T>(
  targets: T[],
  purge: (target: T) => Promise<boolean | void>,
): Promise<PurgeResult> {
  const result: PurgeResult = { count: 0, errors: [] };
  for (const target of targets) {
    try {
      if ((await purge(target)) !== false) result.count += 1;
    } catch (error) {
      result.errors.push(error);
    }
  }
  return result;
}
