import assert from 'node:assert/strict';
import { test } from 'node:test';

import { purgeUser } from '../users/purge_user.js';
import { setUpFirestore } from './helpers.js';

const db = setUpFirestore('purge-users', ['users', 'fcmInstallations']);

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
