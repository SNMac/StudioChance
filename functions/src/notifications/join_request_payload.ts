import type { FidMessage } from 'firebase-admin/messaging';

import { buildFidMessage } from './fid_message.js';

/**
 * 푸시 payload의 `data.type` 값. Flutter의 `joinRequestNotificationType`과 동일해야 한다
 * (계약 테스트 `contract/shared_constants.test.ts`가 검사한다).
 */
export const JOIN_REQUEST_TYPE = 'joinRequest';

/** 관리자 기기(FID)마다 가입 신청 알림 메시지를 만든다. */
export function buildJoinRequestMessages(params: {
  fids: string[];
  applicantName: string;
  applicantUid: string;
  storeId: string;
  storeName: string;
}): FidMessage[] {
  const body = `${params.applicantName} 님이 ${params.storeName} 가입을 신청했습니다.`;

  return params.fids.map((fid) =>
    buildFidMessage(
      fid,
      { title: '가입 신청', body },
      {
        type: JOIN_REQUEST_TYPE,
        storeId: params.storeId,
        applicantUid: params.applicantUid,
      },
    ),
  );
}
