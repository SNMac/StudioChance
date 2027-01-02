import { after, before, beforeEach, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  type RulesTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  Timestamp,
  updateDoc,
  where,
} from 'firebase/firestore';

import { createTestEnv } from './helpers.js';

let env: RulesTestEnvironment;

/** 기기의 FID. Rules가 22자 base64url만 받는다 */
const PHONE = 'cPhone-00000000000_001';
const TABLET = 'cTablet-0000000000_002';

before(async () => {
  env = await createTestEnv('fcm-installations-rules');
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), `fcmInstallations/${PHONE}`), {
      uid: 'u1',
      updatedAt: Timestamp.now(),
    });
  });
});

const dbOf = (uid: string) => env.authenticatedContext(uid).firestore();

/** 앱이 등록할 때 쓰는 모양 (UserFirestoreDataSource.saveFcmInstallation) */
const installationOf = (uid: string) => ({ uid, updatedAt: serverTimestamp() });

test('새 기기를 자기 것으로 등록할 수 있다', async () => {
  await assertSucceeds(
    setDoc(doc(dbOf('u1'), `fcmInstallations/${TABLET}`), installationOf('u1')),
  );
});

test('이미 등록한 자기 기기를 다시 등록할 수 있다', async () => {
  await assertSucceeds(
    setDoc(doc(dbOf('u1'), `fcmInstallations/${PHONE}`), installationOf('u1')),
  );
});

test('같은 기기에서 다른 계정이 등록하면 소유자가 옮겨 간다', async () => {
  await assertSucceeds(
    setDoc(doc(dbOf('u2'), `fcmInstallations/${PHONE}`), installationOf('u2')),
  );
  await assertFails(getDoc(doc(dbOf('u1'), `fcmInstallations/${PHONE}`)));
  await assertSucceeds(getDoc(doc(dbOf('u2'), `fcmInstallations/${PHONE}`)));
});

test('기기를 다른 사람 것으로 등록하지 못한다', async () => {
  // 새 문서와 자기 문서 어느 쪽으로도 남에게 알림을 떠넘길 수 없어야 한다
  await assertFails(
    setDoc(doc(dbOf('u1'), `fcmInstallations/${TABLET}`), installationOf('u2')),
  );
  await assertFails(
    setDoc(doc(dbOf('u1'), `fcmInstallations/${PHONE}`), installationOf('u2')),
  );
});

test('비로그인 사용자는 등록하지 못한다', async () => {
  const db = env.unauthenticatedContext().firestore();
  await assertFails(setDoc(doc(db, `fcmInstallations/${TABLET}`), installationOf('u1')));
});

test('FID 형식이 아닌 문서 ID로는 등록하지 못한다', async () => {
  const register = (id: string) =>
    setDoc(doc(dbOf('u1'), 'fcmInstallations', id), installationOf('u1'));

  // SDK가 만드는 첫 글자는 c~f지만 서버가 다른 FID를 줄 수도 있어 첫 글자는 제한하지 않는다
  await assertSucceeds(register('0AZaz9_-AZaz9_-AZaz9_-'));

  await assertFails(register('a'.repeat(21)));
  await assertFails(register('a'.repeat(23)));
  for (const invalid of ['.', '=', '+', ' ', '가', '\n']) {
    await assertFails(register('a'.repeat(21) + invalid));
  }
});

test('FID 형식이 아닌 문서는 이미 있어도 고치지 못하고 지울 수만 있다', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'fcmInstallations/old'), {
      uid: 'u1',
      updatedAt: Timestamp.now(),
    });
  });
  const old = doc(dbOf('u1'), 'fcmInstallations/old');
  await assertFails(setDoc(old, installationOf('u1')));
  await assertSucceeds(getDoc(old));
  await assertSucceeds(deleteDoc(old));
});

test('정해진 필드 말고는 쓰지 못한다', async () => {
  const phone = doc(dbOf('u1'), `fcmInstallations/${PHONE}`);
  await assertFails(setDoc(phone, { ...installationOf('u1'), memo: '추가 필드' }));
  await assertFails(setDoc(phone, { uid: 'u1' }));
});

test('갱신 시각은 서버 시각으로만 쓸 수 있다', async () => {
  await assertFails(
    updateDoc(doc(dbOf('u1'), `fcmInstallations/${PHONE}`), {
      updatedAt: Timestamp.fromDate(new Date('2099-01-01')),
    }),
  );
});

test('자기 기기는 uid로 조회해 지울 수 있다', async () => {
  // 계정 삭제가 쓰는 조회다
  const db = dbOf('u1');
  await assertSucceeds(
    getDocs(query(collection(db, 'fcmInstallations'), where('uid', '==', 'u1'))),
  );
  await assertSucceeds(deleteDoc(doc(db, `fcmInstallations/${PHONE}`)));
});

test('다른 사람의 기기는 읽지 못한다', async () => {
  const db = dbOf('u2');
  await assertFails(getDoc(doc(db, `fcmInstallations/${PHONE}`)));
  await assertFails(
    getDocs(query(collection(db, 'fcmInstallations'), where('uid', '==', 'u1'))),
  );
  await assertFails(getDocs(collection(db, 'fcmInstallations')));
});

test('다른 사람의 기기는 지우지 못한다', async () => {
  await assertFails(deleteDoc(doc(dbOf('u2'), `fcmInstallations/${PHONE}`)));
});
