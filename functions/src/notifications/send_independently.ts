import { logger } from 'firebase-functions/v2';

/**
 * [items]마다 알림을 보낸다. 하나가 실패해도 나머지를 끝까지 보낸 뒤 실패를 한 번에 던진다.
 *
 * - [send]: 항목 하나의 알림을 보낸다
 * - [label]: 로그에 남길 알림 이름 (예: '가입 신청 알림')
 * - [logContextOf]: 실패 로그에 함께 남길 값 (storeId 등)
 */
export async function sendIndependently<T>(params: {
  items: T[];
  send: (item: T) => Promise<void>;
  label: string;
  logContextOf: (item: T) => Record<string, unknown>;
}): Promise<void> {
  const { items, send, label, logContextOf } = params;

  const errors: unknown[] = [];
  for (const item of items) {
    try {
      await send(item);
    } catch (error) {
      errors.push(error);
      // 던지는 AggregateError를 문자열로 남기면 원인이 빠지므로 항목마다 남긴다
      logger.error(`${label} 한 건 발송 실패`, { ...logContextOf(item), error: String(error) });
    }
  }
  if (errors.length > 0) {
    throw new AggregateError(errors, `${label} ${items.length}건 중 ${errors.length}건 발송 실패`);
  }
}
