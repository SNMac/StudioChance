import assert from 'node:assert/strict';
import { after, before, beforeEach, test } from 'node:test';

import { type App, deleteApp, initializeApp } from 'firebase-admin/app';
import { type Firestore, getFirestore } from 'firebase-admin/firestore';

import { projectIdFor } from '../rules/helpers.js';
import { purgeUser } from '../users/purge_deleted_users.js';

let app: App;
let db: Firestore;

before(() => {
  app = initializeApp({ projectId: projectIdFor('purge-users') }, 'purge-users');
  db = getFirestore(app);
});

after(async () => {
  await deleteApp(app);
});

beforeEach(async () => {
  await db.recursiveDelete(db.collection('users'));
  await db.recursiveDelete(db.collection('fcmInstallations'));
});

test('사용자 문서와 하위 문서·남아 있는 기기 등록을 지우고 다른 사용자의 기기는 남긴다', async () => {
  await db.doc('users/gone').set({ nickname: '삭제됨' });
  await db.doc('users/gone/private/account').set({ email: 'gone@example.com' });
  await db.doc('users/gone/storeInfos/s1').set({ name: '점포' });
  await db.doc('fcmInstallations/gone-phone').set({ uid: 'gone' });
  await db.doc('fcmInstallations/other-phone').set({ uid: 'other' });

  await purgeUser(db, db.doc('users/gone'));

  assert.equal((await db.doc('users/gone').get()).exists, false);
  assert.deepEqual(await db.doc('users/gone').listCollections(), []);
  assert.equal((await db.doc('fcmInstallations/gone-phone').get()).exists, false);
  assert.equal((await db.doc('fcmInstallations/other-phone').get()).exists, true);
});
