import assert from 'node:assert/strict';
import { after, before, beforeEach, test } from 'node:test';

import { type App, deleteApp, initializeApp } from 'firebase-admin/app';
import { type Firestore, getFirestore } from 'firebase-admin/firestore';

import { findFidsOf } from '../notifications/fcm_installations.js';
import { projectIdFor } from '../rules/helpers.js';

// `in` 조건에 넣을 수 있는 값의 개수 제한은 실제 Firestore 동작으로만 확인할 수 있다.

let app: App;
let db: Firestore;

before(() => {
  app = initializeApp({ projectId: projectIdFor('fcm-installations') }, 'fcm-installations');
  db = getFirestore(app);
});

after(async () => {
  await deleteApp(app);
});

beforeEach(async () => {
  await db.recursiveDelete(db.collection('fcmInstallations'));
});

/** 앱이 쓰는 모양(user_data_source.dart)에서 조회에 쓰이는 필드만 담는다 */
const register = (fid: string, uid: string) => db.doc(`fcmInstallations/${fid}`).set({ uid });

test('사용자의 모든 기기 FID를 찾고 다른 사용자의 기기는 빼놓는다', async () => {
  await register('u1-phone', 'u1');
  await register('u1-tablet', 'u1');
  await register('u2-phone', 'u2');
  await register('u3-phone', 'u3');

  const fids = await findFidsOf(db, ['u1', 'u2']);

  assert.deepEqual(fids.sort(), ['u1-phone', 'u1-tablet', 'u2-phone']);
});

test('기기가 다른 계정으로 넘어가면 새 소유자의 기기로만 찾는다', async () => {
  await register('shared-phone', 'u1');
  await register('shared-phone', 'u2');

  assert.deepEqual(await findFidsOf(db, ['u1']), []);
  assert.deepEqual(await findFidsOf(db, ['u2']), ['shared-phone']);
});

test('사용자가 한 번에 조회할 수 있는 수를 넘어도 모두 찾는다', async () => {
  const uids = Array.from({ length: 65 }, (_, index) => `u${index}`);
  await Promise.all(uids.map((uid) => register(`${uid}-phone`, uid)));

  const fids = await findFidsOf(db, uids);

  assert.equal(new Set(fids).size, 65);
});

test('사용자가 없으면 빈 배열을 반환한다', async () => {
  assert.deepEqual(await findFidsOf(db, []), []);
});
