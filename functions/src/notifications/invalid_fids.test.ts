import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { BatchResponse } from 'firebase-admin/messaging';

import { invalidFidsFrom } from './invalid_fids.js';

/** 테스트용 BatchResponse 조립 헬퍼 */
function batchResponse(codes: (string | null)[]): BatchResponse {
  return {
    successCount: codes.filter((c) => c === null).length,
    failureCount: codes.filter((c) => c !== null).length,
    responses: codes.map((code) =>
      code === null
        ? { success: true, messageId: 'ok' }
        : { success: false, error: { code, message: code } },
    ),
  } as unknown as BatchResponse;
}

test('등록이 풀린 FID만 반환한다', () => {
  const response = batchResponse([
    null,
    'messaging/installation-id-not-registered',
    null,
  ]);

  assert.deepEqual(invalidFidsFrom(response, ['f1', 'f2', 'f3']), ['f2']);
});

test('일시적 오류는 제거 대상이 아니다', () => {
  const response = batchResponse(['messaging/server-unavailable']);

  assert.deepEqual(invalidFidsFrom(response, ['f1']), []);
});

test('invalid-argument는 FID가 아닌 메시지 전체에 대한 오류이므로 제거 대상이 아니다', () => {
  // 공유 필드 오류로 배치 전체가 함께 실패했을 수 있어, 포함하면 정상 FID까지 지운다
  const response = batchResponse([
    'messaging/invalid-argument',
    'messaging/invalid-argument',
  ]);

  assert.deepEqual(invalidFidsFrom(response, ['f1', 'f2']), []);
});

test('모두 성공하면 빈 배열을 반환한다', () => {
  assert.deepEqual(invalidFidsFrom(batchResponse([null, null]), ['f1', 'f2']), []);
});
