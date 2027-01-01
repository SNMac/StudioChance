import assert from 'node:assert/strict';
import { after, before, mock, test } from 'node:test';

import { syncHolidays } from '../holidays/sync_holidays.js';
import { setUpFirestore } from './helpers.js';

const db = setUpFirestore('sync-holidays', ['holidays']);

before(() => {
  process.env.DATA_GO_KR_SERVICE_KEY = 'test-key';
});

after(() => mock.restoreAll());

test('공식 공휴일을 받지 못하면 예측을 저장한 뒤 실패로 끝나 스케줄러가 다시 실행한다', async () => {
  // 연결 시간 초과를 성공으로 끝내면 스케줄러가 재시도하지 않아 다음 날까지 갱신이 밀린다 (#114)
  mock.method(globalThis, 'fetch', async () => {
    throw new TypeError('fetch failed', {
      cause: Object.assign(new Error('Connect Timeout Error'), {
        code: 'UND_ERR_CONNECT_TIMEOUT',
      }),
    });
  });

  await assert.rejects(
    async () => syncHolidays.run({ scheduleTime: new Date().toISOString() }),
    /공식 공휴일/,
  );

  const saved = await db.doc('holidays/2050').get();
  assert.equal(saved.get('source'), 'predicted');
});
