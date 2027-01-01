import assert from 'node:assert/strict';
import { after, before, beforeEach, test } from 'node:test';

import { type App, deleteApp, initializeApp } from 'firebase-admin/app';
import { type Firestore, getFirestore } from 'firebase-admin/firestore';

import { backfillPastHolidays } from '../holidays/backfill_past_holidays.js';
import { projectIdFor } from '../rules/helpers.js';

let app: App;
let db: Firestore;

before(() => {
  app = initializeApp({ projectId: projectIdFor('backfill-past-holidays') }, 'backfill');
  db = getFirestore(app);
});

after(() => deleteApp(app));

beforeEach(async () => {
  await db.recursiveDelete(db.collection('holidays'));
});

/** 그 달의 공휴일 응답. [day]가 없으면 공휴일이 없는 달이다 */
function monthResponse(year: number, month: number, day?: number): Response {
  const locdate = year * 10000 + month * 100 + (day ?? 0);
  return Response.json({
    response: {
      header: { resultCode: '00', resultMsg: 'NORMAL SERVICE.' },
      body: { items: day ? { item: { dateName: '공휴일', isHoliday: 'Y', locdate } } : '' },
    },
  });
}

/** 연·월마다 [respond]로 응답하는 API. 조회한 연도를 모은다 */
function fakeApi(respond: (year: number, month: number) => Response) {
  const requestedYears = new Set<number>();
  return {
    requestedYears,
    deps: {
      fetch: async (url: string) => {
        const params = new URL(url).searchParams;
        const year = Number(params.get('solYear'));
        requestedYears.add(year);
        return respond(year, Number(params.get('solMonth')));
      },
      sleep: async () => {},
    },
  };
}

test('문서가 없는 과거 연도를 공식 공휴일로 저장한다', async () => {
  const api = fakeApi((year, month) => monthResponse(year, month, month === 3 ? 1 : undefined));

  const results = await backfillPastHolidays(db, 'key', { years: [2010], execute: true }, api.deps);

  const saved = await db.doc('holidays/2010').get();
  assert.deepEqual(saved.get('days'), { '2010-03-01': ['공휴일'] });
  assert.equal(saved.get('source'), 'official');
  assert.ok(saved.get('syncedAt'));
  assert.deepEqual(
    results.map(({ year, outcome }) => ({ year, outcome })),
    [{ year: 2010, outcome: 'saved' }],
  );
});

test('이미 있는 연도는 조회하지도 바꾸지도 않는다', async () => {
  const existing = { days: { '2010-05-05': ['어린이날'] }, source: 'predicted' };
  await db.doc('holidays/2010').set(existing);
  const api = fakeApi((year, month) => monthResponse(year, month, 1));

  const results = await backfillPastHolidays(
    db,
    'key',
    { years: [2010, 2011], execute: true },
    api.deps,
  );

  assert.deepEqual((await db.doc('holidays/2010').get()).data(), existing);
  assert.deepEqual([...api.requestedYears], [2011]);
  assert.deepEqual(
    results.map(({ outcome }) => outcome),
    ['exists', 'saved'],
  );
});

test('공휴일이 하나도 없는 응답은 제공하지 않는 연도로 보고 저장하지 않는다', async () => {
  const api = fakeApi((year, month) => monthResponse(year, month));

  const results = await backfillPastHolidays(db, 'key', { years: [2004], execute: true }, api.deps);

  assert.equal((await db.doc('holidays/2004').get()).exists, false);
  assert.equal(results[0].outcome, 'empty');
});

test('한 달이라도 실패한 연도는 저장하지 않고 다음 연도로 넘어간다', async () => {
  const api = fakeApi((year, month) =>
    year === 2010 && month === 7
      ? new Response('SERVICE ERROR', { status: 500 })
      : monthResponse(year, month, 1),
  );

  const results = await backfillPastHolidays(
    db,
    'key',
    { years: [2010, 2011], execute: true },
    api.deps,
  );

  assert.equal((await db.doc('holidays/2010').get()).exists, false);
  assert.equal((await db.doc('holidays/2011').get()).exists, true);
  assert.deepEqual(
    results.map(({ outcome }) => outcome),
    ['failed', 'saved'],
  );
});

test('실행하라고 하지 않으면 조회만 하고 저장하지 않는다', async () => {
  const api = fakeApi((year, month) => monthResponse(year, month, 1));

  const results = await backfillPastHolidays(
    db,
    'key',
    { years: [2010], execute: false },
    api.deps,
  );

  assert.equal((await db.doc('holidays/2010').get()).exists, false);
  assert.equal(results[0].outcome, 'fetched');
});
