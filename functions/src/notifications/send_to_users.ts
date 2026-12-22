import { getFirestore } from 'firebase-admin/firestore';
import { type FidMessage, getMessaging } from 'firebase-admin/messaging';
import { logger } from 'firebase-functions/v2';

import { deleteFcmInstallations, findFidsOf } from './fcm_installations.js';
import { invalidFidsFrom } from './invalid_fids.js';

/** 알림 문구에 쓸 사용자 표시 이름 (닉네임 → 이름 → '알 수 없는 사용자') */
export async function displayNameOf(uid: string): Promise<string> {
  const userDoc = await getFirestore().doc(`users/${uid}`).get();
  return (
    (userDoc.get('nickname') as string | undefined) ??
    (userDoc.get('name') as string | undefined) ??
    '알 수 없는 사용자'
  );
}

/**
 * [uids]의 모든 기기에 알림을 보내고, 등록이 풀린 FID는 `fcmInstallations`에서 지운다.
 *
 * - [buildMessages]: 모은 FID로 보낼 메시지를 만든다
 * - [label]: 로그에 남길 알림 이름 (예: '가입 신청 알림')
 * - [logContext]: 로그에 함께 남길 값 (storeId 등)
 */
export async function sendToUsers(params: {
  uids: string[];
  buildMessages: (fids: string[]) => FidMessage[];
  label: string;
  logContext: Record<string, unknown>;
}): Promise<void> {
  const { uids, buildMessages, label, logContext } = params;
  if (uids.length === 0) return;

  const db = getFirestore();
  const fids = await findFidsOf(db, uids);
  if (fids.length === 0) {
    logger.warn(`수신자에게 등록된 기기가 없어 ${label}을 건너뜁니다`, { ...logContext, uids });
    return;
  }

  const response = await getMessaging().sendEach(buildMessages(fids));

  logger.info(`${label} 발송 완료`, {
    ...logContext,
    successCount: response.successCount,
    failureCount: response.failureCount,
    // 실패 코드를 남겨야 정리 대상이 아닌 영구 실패 기기를 사후에 식별할 수 있다
    ...(response.failureCount > 0 && {
      failureCodes: response.responses
        .filter((result) => !result.success)
        .map((result) => result.error?.code ?? 'unknown'),
    }),
  });

  const expiredFids = invalidFidsFrom(response, fids);
  if (expiredFids.length === 0) return;

  await deleteFcmInstallations(db, expiredFids);
  logger.info('등록이 풀린 FID 정리', { ...logContext, count: expiredFids.length });
}
