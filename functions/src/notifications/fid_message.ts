import type { FidMessage } from 'firebase-admin/messaging';

/**
 * Android 알림 채널 ID.
 * AndroidManifest의 `default_notification_channel_id`,
 * Flutter의 `notificationChannelId`와 반드시 동일해야 한다
 * (계약 테스트 `contract/shared_constants.test.ts`가 검사한다).
 */
export const ANDROID_CHANNEL_ID = 'sc_default';

/**
 * 기기(FID) 하나에 보낼 알림 메시지를 만든다. 모든 알림이 같은 채널·소리를 쓴다.
 * iOS 배지는 보내지 않는다 — 앱에 배지를 지우는 코드가 없어 한 번 붙으면 계속 남는다.
 */
export function buildFidMessage(
  fid: string,
  notification: { title: string; body: string },
  data: Record<string, string>,
): FidMessage {
  return {
    fid,
    notification,
    data,
    android: {
      priority: 'high',
      notification: {
        channelId: ANDROID_CHANNEL_ID,
      },
    },
    apns: {
      payload: {
        aps: {
          sound: 'default',
        },
      },
    },
  };
}
