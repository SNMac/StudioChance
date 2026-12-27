import { test } from 'node:test';
import assert from 'node:assert/strict';

import { deleteRemovedInstances } from './delete_analytics_data.js';

const PHONE = 'a'.repeat(32);
const TABLET = 'B'.repeat(32);
const consent = { version: 1 };

/** Google에 보낸 삭제 요청을 모은다. `failing`에 있는 설치 ID는 실패한다 */
function recorder(failing: string[] = []) {
  const sent: { url: string; body: unknown }[] = [];
  return {
    sent,
    send: async (url: string, body: { appInstanceId: string }) => {
      sent.push({ url, body });
      if (failing.includes(body.appInstanceId)) throw new Error('HTTP 503');
    },
  };
}

test('동의를 철회하면 계정에 적힌 모든 기기의 데이터를 지우도록 요청한다', async () => {
  const { sent, send } = recorder();

  const count = await deleteRemovedInstances({
    before: { usageDataConsent: consent, analyticsInstanceIds: [PHONE, TABLET] },
    after: { email: 'a@example.com' },
    propertyId: '123',
    send,
  });

  const url = 'https://analyticsadmin.googleapis.com/v1alpha/properties/123:submitUserDeletion';
  assert.deepEqual(sent, [
    { url, body: { appInstanceId: PHONE } },
    { url, body: { appInstanceId: TABLET } },
  ]);
  assert.equal(count, 2);
});

test('계정 문서가 지워지면 적혀 있던 모든 기기의 데이터를 지우도록 요청한다', async () => {
  const { sent, send } = recorder();

  await deleteRemovedInstances({
    before: { analyticsInstanceIds: [PHONE, TABLET] },
    after: undefined,
    propertyId: '123',
    send,
  });

  assert.equal(sent.length, 2);
});

test('가입·로그인 기록·기기 추가처럼 사라진 ID가 없는 쓰기에는 요청하지 않는다', async () => {
  const { sent, send } = recorder();
  const writes = [
    { before: undefined, after: { email: 'a@example.com' } },
    { before: { analyticsInstanceIds: [PHONE] }, after: { analyticsInstanceIds: [PHONE] } },
    { before: { analyticsInstanceIds: [PHONE] }, after: { analyticsInstanceIds: [PHONE, TABLET] } },
  ];

  for (const write of writes) {
    await deleteRemovedInstances({ ...write, propertyId: '123', send });
  }

  assert.deepEqual(sent, []);
});

test('한 기기의 요청이 실패해도 나머지를 모두 요청한 뒤 실패로 끝나 재시도하게 한다', async () => {
  const { sent, send } = recorder([PHONE]);

  await assert.rejects(
    deleteRemovedInstances({
      before: { analyticsInstanceIds: [PHONE, TABLET] },
      after: {},
      propertyId: '123',
      send,
    }),
  );

  assert.equal(sent.length, 2);
});
