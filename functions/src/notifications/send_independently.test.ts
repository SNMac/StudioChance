import assert from 'node:assert/strict';
import { test } from 'node:test';

import { sendIndependently } from './send_independently.js';

test('첫 항목이 실패해도 둘째 항목을 보내고, 끝난 뒤 실패를 모아 던진다', async () => {
  const failure = new Error('이름 조회 실패');
  const sent: string[] = [];

  await assert.rejects(
    sendIndependently({
      items: ['first', 'second'],
      send: async (item) => {
        if (item === 'first') throw failure;
        sent.push(item);
      },
      label: '가입 신청 알림',
      logContextOf: () => ({ storeId: 'store1' }),
    }),
    (error: unknown) => {
      assert.ok(error instanceof AggregateError);
      assert.deepEqual(error.errors, [failure]);
      return true;
    },
  );

  assert.deepEqual(sent, ['second']);
});

test('모두 보냈으면 예외를 던지지 않는다', async () => {
  const sent: string[] = [];

  await sendIndependently({
    items: ['first', 'second'],
    send: async (item) => {
      sent.push(item);
    },
    label: '가입 신청 알림',
    logContextOf: () => ({ storeId: 'store1' }),
  });

  assert.deepEqual(sent, ['first', 'second']);
});
