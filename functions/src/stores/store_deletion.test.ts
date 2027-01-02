import assert from 'node:assert/strict';
import { test } from 'node:test';

import { removedAtOf } from './store_deletion.js';

const now = new Date('2027-01-10T00:00:00Z');

test('지운 시각은 함수가 실행된 시각이 아니라 이벤트가 발생한 시각이다', () => {
  assert.deepEqual(
    removedAtOf('2027-01-09T23:59:00.123456Z', now),
    new Date('2027-01-09T23:59:00.123Z'),
  );
});

test('이벤트 시각이 없거나 읽을 수 없으면 현재 시각으로 본다', () => {
  assert.deepEqual(removedAtOf(undefined, now), now);
  assert.deepEqual(removedAtOf('', now), now);
  assert.deepEqual(removedAtOf('시각 아님', now), now);
});
