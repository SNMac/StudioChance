import { initializeApp } from 'firebase-admin/app';
import { logger } from 'firebase-functions/v2';
import { onDocumentUpdatedWithAuthContext } from 'firebase-functions/v2/firestore';

import { buildJoinRequestMessages } from './notifications/join_request_payload.js';
import { adminUidsOf } from './notifications/member_role.js';
import {
  buildMembershipMessages,
  classifyMembershipChanges,
  type StoreSnapshot,
} from './notifications/membership_change.js';
import { sendIndependently } from './notifications/send_independently.js';
import { displayNameOf, sendToUsers } from './notifications/send_to_users.js';
import { collectNewWaitingUids } from './notifications/waiting_member_diff.js';

initializeApp();

export { issueInviteCode } from './invite/issue_invite_code.js';
export { lookupInviteCode } from './invite/lookup_invite_code.js';
export { getServerTime } from './time/get_server_time.js';
export { syncHolidays } from './holidays/sync_holidays.js';
export { deleteAnalyticsData } from './analytics/delete_analytics_data.js';
export {
  notifyNewAnrIssue,
  notifyNewFatalIssue,
  notifyNewNonfatalIssue,
  notifyRegression,
  notifyVelocityAlert,
} from './crashlytics/notify_discord.js';
export { cascadeStoreDelete } from './stores/cascade_store_delete.js';
export { purgeDeletedUsers } from './users/purge_deleted_users.js';

/** 점포 문서 수정 하나에서 두 알림이 공통으로 쓰는 값 */
type StoreUpdate = {
  storeId: string;
  storeName: string;
  before: StoreSnapshot;
  after: StoreSnapshot;
  authId: string | undefined;
};

/**
 * 점포 문서가 수정되면 가입 신청 알림과 멤버 구성 변화 알림을 보낸다.
 *
 * Firestore 트리거는 바뀐 필드로 거를 수 없어 점포 정보·요금표 수정에도 실행된다.
 * 두 알림을 함수 하나에 모아 수정 1회당 실행을 1회로 줄인다.
 * 두 알림은 서로 독립적이므로 한쪽이 실패해도 다른 쪽은 끝까지 보낸다.
 *
 * 쓴 사람(`authId`)으로 나가기와 추방, 신청 취소와 거절을 구분하므로 auth context
 * 트리거를 쓴다. Firestore 리전(asia-northeast3)과 함수 리전을 반드시 일치시킨다.
 */
export const notifyOnStoreUpdate = onDocumentUpdatedWithAuthContext(
  {
    document: 'stores/{storeId}',
    region: 'asia-northeast3',
  },
  async (event) => {
    const before = event.data?.before.data() as StoreSnapshot | undefined;
    const after = event.data?.after.data() as StoreSnapshot | undefined;
    if (!before || !after) return;

    const update: StoreUpdate = {
      storeId: event.params.storeId,
      storeName: (event.data?.after.get('name') as string | undefined) ?? '점포',
      before,
      after,
      authId: event.authId,
    };

    const notifications = [
      { label: '가입 신청 알림', send: notifyNewJoinRequests },
      { label: '멤버 구성 변화 알림', send: notifyMembershipChanges },
    ];
    const results = await Promise.allSettled(notifications.map(({ send }) => send(update)));

    const errors: unknown[] = [];
    results.forEach((result, index) => {
      if (result.status === 'fulfilled') return;
      errors.push(result.reason);
      // AggregateError 안의 원인은 로그에서 찾기 어려우므로 알림마다 남긴다.
      // Error 객체는 구조화 로그에서 {}로 직렬화되므로 문자열로 바꾼다
      logger.error(`${notifications[index].label} 발송 실패`, {
        storeId: update.storeId,
        error: String(result.reason),
      });
    });
    if (errors.length > 0) {
      throw new AggregateError(errors, '점포 수정 알림 일부 발송 실패');
    }
  },
);

/**
 * 점포 대기 명단(`waitingMemberById`)에 새 신청자가 추가되면
 * 해당 점포 관리자(ADMIN)의 모든 기기에 푸시 알림을 보낸다.
 */
async function notifyNewJoinRequests({
  storeId,
  storeName,
  before,
  after,
}: StoreUpdate): Promise<void> {
  const newApplicantUids = collectNewWaitingUids(
    before.waitingMemberById,
    after.waitingMemberById,
  );
  if (newApplicantUids.length === 0) return;

  const adminUids = adminUidsOf(after.memberById);
  if (adminUids.length === 0) {
    logger.warn('관리자가 없어 가입 신청 알림을 건너뜁니다', { storeId });
    return;
  }

  const label = '가입 신청 알림';
  await sendIndependently({
    items: newApplicantUids,
    send: async (applicantUid) => {
      const applicantName = await displayNameOf(applicantUid);
      await sendToUsers({
        // 신청자 본인에게는 보내지 않는다 (정상 흐름에서는 발생하지 않지만 방어적으로 처리)
        uids: adminUids.filter((uid) => uid !== applicantUid),
        buildMessages: (fids) =>
          buildJoinRequestMessages({
            fids,
            applicantName,
            applicantUid,
            storeId,
            storeName,
          }),
        label,
        logContext: { storeId, applicantUid },
      });
    },
    label,
    logContextOf: () => ({ storeId }),
  });
}

/**
 * 점포 멤버 구성이 바뀌면(관리자 위임·점포 나가기·추방·가입 승인·거절·점포 삭제)
 * 당사자에게 푸시 알림을 보낸다. 분류 규칙은 `classifyMembershipChanges` 참고.
 * 새 가입 신청은 `notifyNewJoinRequests`가 담당한다.
 */
async function notifyMembershipChanges({
  storeId,
  storeName,
  before,
  after,
  authId,
}: StoreUpdate): Promise<void> {
  const changes = classifyMembershipChanges(before, after, authId);
  if (changes.length === 0) return;

  const label = '멤버 구성 변화 알림';
  await sendIndependently({
    items: changes,
    send: async (change) => {
      const subjectName = change.subjectUid ? await displayNameOf(change.subjectUid) : '';
      await sendToUsers({
        uids: change.recipientUids,
        buildMessages: (fids) =>
          buildMembershipMessages({ fids, event: change, storeId, storeName, subjectName }),
        label,
        logContext: { storeId, type: change.type },
      });
    },
    label,
    logContextOf: (change) => ({ storeId, type: change.type }),
  });
}
