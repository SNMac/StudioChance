import assert from 'node:assert/strict';
import { after, before, beforeEach, test } from 'node:test';

import { type App, deleteApp, initializeApp } from 'firebase-admin/app';
import { type Auth, getAuth } from 'firebase-admin/auth';
import { type Firestore, getFirestore, Timestamp } from 'firebase-admin/firestore';

import { projectIdFor } from '../rules/helpers.js';
import { purgeUnfinishedSignUps } from '../users/purge_unfinished_sign_ups.js';

let app: App;
let auth: Auth;
let db: Firestore;

before(() => {
  app = initializeApp({ projectId: projectIdFor('unfinished') }, 'unfinished');
  auth = getAuth(app);
  db = getFirestore(app);
});

after(async () => {
  await deleteApp(app);
});

beforeEach(async () => {
  await db.recursiveDelete(db.collection('users'));
  const { users } = await auth.listUsers();
  await auth.deleteUsers(users.map((user) => user.uid));
});

/** 방금 만든 계정을 [days]일 뒤에 정리한다. 에뮬레이터의 계정 생성 시각은 정할 수 없다 */
async function purgeAfterDays(days: number): Promise<number> {
  const { count, errors } = await purgeUnfinishedSignUps(db, auth, daysLater(days));
  assert.deepEqual(errors, []);
  return count;
}

function daysLater(days: number): Date {
  return new Date(Date.now() + days * 24 * 60 * 60 * 1000);
}

/** [target]의 메서드 일부만 바꾼 것. 정리하는 도중에 끼어들거나 실패하게 만든다 */
function withOverrides<T extends object>(target: T, overrides: Partial<T>): T {
  return new Proxy(target, {
    get(_, key) {
      const value = Reflect.get(key in overrides ? overrides : target, key);
      return typeof value === 'function' ? value.bind(target) : value;
    },
  });
}

async function remainingUids(): Promise<string[]> {
  return (await auth.listUsers()).users.map((user) => user.uid).sort();
}

/** 로그인만 한 사용자. 앱은 로그인하는 순간 닉네임이 null인 문서를 만든다 */
async function signIn(uid: string): Promise<void> {
  await auth.createUser({ uid, email: `${uid}@example.com` });
  await db.doc(`users/${uid}`).set({ nickname: null });
  await db.doc(`users/${uid}/private/account`).set({ email: `${uid}@example.com` });
}

test('닉네임을 정하지 않은 채 30일이 지난 계정은 로그인 정보와 문서를 모두 지운다', async () => {
  await signIn('abandoned');

  assert.equal(await purgeAfterDays(31), 1);

  assert.deepEqual(await remainingUids(), []);
  assert.equal((await db.doc('users/abandoned').get()).exists, false);
  assert.equal((await db.doc('users/abandoned/private/account').get()).exists, false);
});

test('30일이 지나지 않은 계정은 가입을 마치지 않았어도 남긴다', async () => {
  await signIn('recent');

  assert.equal(await purgeAfterDays(29), 0);

  assert.deepEqual(await remainingUids(), ['recent']);
  assert.equal((await db.doc('users/recent').get()).exists, true);
});

test('가입을 마친 계정은 남긴다', async () => {
  await signIn('member');
  await db.doc('users/member').update({ nickname: '지수' });

  assert.equal(await purgeAfterDays(31), 0);

  assert.deepEqual(await remainingUids(), ['member']);
  assert.equal((await db.doc('users/member').get()).get('nickname'), '지수');
  assert.equal((await db.doc('users/member/private/account').get()).exists, true);
});

test('로그인했지만 사용자 문서를 만들지 못한 계정도 지운다', async () => {
  await auth.createUser({ uid: 'no-doc' });

  assert.equal(await purgeAfterDays(31), 1);

  assert.deepEqual(await remainingUids(), []);
});

// 앱의 계정 삭제는 문서를 정리한 뒤 마지막에 로그인 정보를 지운다. 거기서 실패하면 이메일이 남는다
test('계정을 삭제했는데 남은 로그인 정보는 지우고, 작성한 예약에 보일 닉네임은 남긴다', async () => {
  await auth.createUser({ uid: 'deleted', email: 'deleted@example.com' });
  await db.doc('users/deleted').set({ nickname: '지수', deletedAt: Timestamp.now() });

  await purgeAfterDays(31);

  assert.deepEqual(await remainingUids(), []);
  assert.equal((await db.doc('users/deleted').get()).get('nickname'), '지수');
});

// Auth는 계정 목록을 1,000개씩 나눠 준다
test('계정이 1,000개를 넘어도 모두 확인한다', async () => {
  const members = Array.from({ length: 1000 }, (_, i) => `member-${String(i).padStart(4, '0')}`);
  await auth.importUsers(members.map((uid) => ({ uid })));
  const writer = db.bulkWriter();
  for (const uid of members) void writer.set(db.doc(`users/${uid}`), { nickname: '멤버' });
  await writer.close();
  await signIn('z-abandoned');

  assert.equal(await purgeAfterDays(31), 1);

  assert.equal((await db.doc('users/z-abandoned').get()).exists, false);
});

// 계정을 삭제해도 다른 기기의 세션은 최대 1시간 살아 있다. 그 사이 앱을 켜면 이메일과 이름이 담긴
// 문서가 새 사용자로 다시 만들어진다
test('로그인 정보가 없는데 다시 만들어진 사용자 문서는 30일을 기다리지 않고 지운다', async () => {
  await db.doc('users/ghost').set({ nickname: null });
  await db.doc('users/ghost/private/account').set({ email: 'ghost@example.com' });
  await signIn('recent');

  assert.equal(await purgeAfterDays(0), 1);

  assert.equal((await db.doc('users/ghost').get()).exists, false);
  assert.equal((await db.doc('users/ghost/private/account').get()).exists, false);
  assert.equal((await db.doc('users/recent').get()).exists, true);
});

// 로그인만 해 두었던 사람이 정리하는 동안 돌아와 가입할 수 있다
test('정리할 계정을 고른 뒤에 가입을 마친 계정은 남긴다', async () => {
  await signIn('returned');
  const interrupted = withOverrides(db, {
    getAll: async (...refs: Parameters<Firestore['getAll']>) => {
      const docs = await db.getAll(...refs);
      await db.doc('users/returned').update({ nickname: '지수' });
      return docs;
    },
  } as Partial<Firestore>);

  const { count } = await purgeUnfinishedSignUps(interrupted, auth, daysLater(31));

  assert.equal(count, 0);
  assert.deepEqual(await remainingUids(), ['returned']);
  assert.equal((await db.doc('users/returned').get()).get('nickname'), '지수');
  assert.equal((await db.doc('users/returned/private/account').get()).exists, true);
});

// 한 계정이 매주 실패해도 나머지는 처리방침에 적은 기간을 지켜야 한다
test('지우지 못한 계정이 있으면 나머지를 모두 지운 뒤 알린다', async () => {
  await signIn('a-stuck');
  await signIn('b-abandoned');
  const failing = withOverrides(db, {
    recursiveDelete: async (ref: Parameters<Firestore['recursiveDelete']>[0]) => {
      if (ref.id === 'a-stuck') throw new Error('지우지 못함');
      await db.recursiveDelete(ref);
    },
  } as Partial<Firestore>);
  // 한 명씩 나눠 줘서 다음 페이지도 계속 읽는지 본다
  const paged = withOverrides(auth, {
    listUsers: (_: number | undefined, pageToken: string | undefined) =>
      auth.listUsers(1, pageToken),
  } as Partial<Auth>);

  const { count, errors } = await purgeUnfinishedSignUps(failing, paged, daysLater(31));

  assert.equal(count, 1);
  assert.equal(errors.length, 1);
  // 로그인 정보가 남아 있어야 다음 주에 다시 찾는다
  assert.deepEqual(await remainingUids(), ['a-stuck']);

  assert.equal(await purgeAfterDays(31), 1);
  assert.equal((await db.doc('users/a-stuck/private/account').get()).exists, false);
});
