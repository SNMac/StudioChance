import assert from 'node:assert/strict';
import { after, before, beforeEach, test } from 'node:test';

import { type App, deleteApp, initializeApp } from 'firebase-admin/app';
import { type Auth, getAuth } from 'firebase-admin/auth';
import { type Firestore, getFirestore, Timestamp } from 'firebase-admin/firestore';

import { type Role } from '../notifications/member_role.js';
import { projectIdFor } from '../rules/helpers.js';
import {
  deleteAccount,
  planAccountDeletion,
  type StoreDecisions,
} from '../users/delete_account.js';

let app: App;
let auth: Auth;
let db: Firestore;

before(() => {
  app = initializeApp({ projectId: projectIdFor('delete-account') }, 'delete-account');
  auth = getAuth(app);
  db = getFirestore(app);
});

after(async () => {
  await deleteApp(app);
});

beforeEach(async () => {
  for (const collection of ['users', 'stores', 'fcmInstallations']) {
    await db.recursiveDelete(db.collection(collection));
  }
  await auth.deleteUsers((await auth.listUsers()).users.map(({ uid }) => uid));

  await seedUser('me', '지수');
  await seedUser('other', '민수');
});

async function seedUser(uid: string, nickname: string): Promise<void> {
  await auth.createUser({ uid, email: `${uid}@example.com` });
  await db.doc(`users/${uid}`).set({ nickname });
  await db.doc(`users/${uid}/private/account`).set({ email: `${uid}@example.com` });
  await db.doc(`fcmInstallations/${uid}-phone`).set({ uid });
}

/** 점포와, 거기에 속하거나 가입 신청한 사용자의 점포 항목 */
async function seedStore(
  storeId: string,
  members: Record<string, Role>,
  { waiting = {}, ...fields }: { waiting?: Record<string, Role>; deletedAt?: Timestamp } = {},
): Promise<void> {
  const toMap = (roles: Record<string, Role>) =>
    Object.fromEntries(Object.entries(roles).map(([uid, role]) => [uid, { role }]));
  await db.doc(`stores/${storeId}`).set({
    name: `점포 ${storeId}`,
    memberById: toMap(members),
    waitingMemberById: toMap(waiting),
    ...fields,
  });
  for (const [uid, role] of Object.entries({ ...members, ...waiting })) {
    await db.doc(`users/${uid}/storeInfos/${storeId}`).set({ name: `점포 ${storeId}`, role });
  }
}

/** 'me@example.com'이 메일로 요청한 계정 삭제 */
async function deleteMe(decisions: StoreDecisions = {}): Promise<void> {
  await deleteAccount(db, auth, await planAccountDeletion(db, auth, 'me@example.com', decisions));
}

async function memberRoles(storeId: string): Promise<Record<string, Role>> {
  const members = (await db.doc(`stores/${storeId}`).get()).get('memberById');
  return Object.fromEntries(
    Object.entries(members as Record<string, { role: Role }>).map(([uid, { role }]) => [uid, role]),
  );
}

async function exists(documentPath: string): Promise<boolean> {
  return (await db.doc(documentPath).get()).exists;
}

async function remainingUids(): Promise<string[]> {
  return (await auth.listUsers()).users.map(({ uid }) => uid).sort();
}

test('로그인 정보·개인정보·기기 등록을 지우고, 작성한 예약에 보일 닉네임만 남긴다', async () => {
  await deleteMe();

  assert.deepEqual(await remainingUids(), ['other']);
  const user = (await db.doc('users/me').get()).data();
  assert.deepEqual(Object.keys(user ?? {}).sort(), ['deletedAt', 'nickname']);
  assert.equal(user?.nickname, '지수');
  assert.ok(user?.deletedAt instanceof Timestamp);
  assert.equal(await exists('users/me/private/account'), false);
  assert.equal(await exists('fcmInstallations/me-phone'), false);
  assert.equal(await exists('fcmInstallations/other-phone'), true);
});

test('멤버인 점포에서 나가고 가입 신청을 취소하며, 점포와 다른 멤버는 그대로 둔다', async () => {
  await seedStore('joined', { other: 'ADMIN', me: 'STAFF' });
  await seedStore('applied', { other: 'ADMIN' }, { waiting: { me: 'VIEWER' } });

  await deleteMe();

  assert.deepEqual(await memberRoles('joined'), { other: 'ADMIN' });
  assert.deepEqual((await db.doc('stores/applied').get()).get('waitingMemberById'), {});
  assert.equal(await exists('users/me/storeInfos/joined'), false);
  assert.equal(await exists('users/me/storeInfos/applied'), false);
  assert.equal(await exists('users/other/storeInfos/joined'), true);
});

test('다른 멤버가 없는 관리자 점포는 가입 신청이 남아 있어도 영구 삭제한다', async () => {
  await seedStore('solo', { me: 'ADMIN' }, { waiting: { other: 'STAFF' } });

  await deleteMe();

  assert.equal(await exists('stores/solo'), false);
});

// 관리자만 복구할 수 있어 관리자가 떠나면 남겨 둘 이유가 없다 (ADR-0005)
test('관리자로 있던 삭제 예정 점포는 다른 멤버가 있어도 영구 삭제한다', async () => {
  await seedStore('scheduled', { me: 'ADMIN', other: 'STAFF' }, { deletedAt: Timestamp.now() });

  await deleteMe();

  assert.equal(await exists('stores/scheduled'), false);
});

test('다른 멤버가 있는 관리자 점포를 어떻게 할지 정하지 않았으면 아무것도 바꾸지 않고 멈춘다', async () => {
  await seedStore('joined', { other: 'ADMIN', me: 'STAFF' });
  await seedStore('shared', { me: 'ADMIN', other: 'STAFF' });

  const plan = await planAccountDeletion(db, auth, 'me@example.com', {});
  await assert.rejects(deleteAccount(db, auth, plan), /점포 shared/);

  // 운영자가 메일에 적힌 사람을 찾아 위임할 수 있게 다른 멤버를 알려 준다
  const shared = plan.stores.find(({ storeId }) => storeId === 'shared');
  assert.ok(shared?.action === 'undecided');
  assert.deepEqual(shared.otherMembers, [{ uid: 'other', nickname: '민수', role: 'STAFF' }]);
  assert.deepEqual(await remainingUids(), ['me', 'other']);
  assert.deepEqual(await memberRoles('joined'), { other: 'ADMIN', me: 'STAFF' });
  assert.equal(await exists('users/me/private/account'), true);
  assert.equal(await exists('fcmInstallations/me-phone'), true);
});

test('위임할 사람을 정한 점포는 그 사람을 관리자로 바꾸고 나간다', async () => {
  await seedStore('shared', { me: 'ADMIN', other: 'STAFF' });

  await deleteMe({ shared: { delegateTo: 'other' } });

  assert.deepEqual(await memberRoles('shared'), { other: 'ADMIN' });
  assert.equal((await db.doc('users/other/storeInfos/shared').get()).get('role'), 'ADMIN');
  assert.deepEqual(await remainingUids(), ['other']);
});

test('영구 삭제하기로 정한 점포는 다른 멤버가 있어도 영구 삭제한다', async () => {
  await seedStore('shared', { me: 'ADMIN', other: 'STAFF' });

  await deleteMe({ shared: 'permanentlyDelete' });

  assert.equal(await exists('stores/shared'), false);
});

// 점포 ID나 uid를 잘못 적은 채 진행하면 엉뚱한 점포가 지워지거나 위임되지 않는다
test('위임하거나 영구 삭제하라는 점포가 그 대상이 아니면 거부한다', async () => {
  await seedStore('joined', { other: 'ADMIN', me: 'STAFF' });
  await seedStore('shared', { me: 'ADMIN', other: 'STAFF' });

  const wrongDecisions: StoreDecisions[] = [
    { joined: 'permanentlyDelete' },
    { shared: 'permanentlyDelete', typo: 'permanentlyDelete' },
    { joined: { delegateTo: 'other' } },
    { shared: { delegateTo: 'outsider' } },
    { shared: { delegateTo: 'me' } },
  ];
  for (const decisions of wrongDecisions) {
    await assert.rejects(
      planAccountDeletion(db, auth, 'me@example.com', decisions),
      JSON.stringify(decisions),
    );
  }
});

// 앞 단계가 실패했을 때 되돌릴 수 없는 일부터 끝나 있지 않게 한다. 앱의 계정 삭제와 같은 순서다
test('점포 영구 삭제는 다른 점포를 모두 정리한 뒤에 한다', async () => {
  await seedStore('a-solo', { me: 'ADMIN' });
  await seedStore('b-joined', { other: 'ADMIN', me: 'STAFF' });
  await seedStore('c-applied', { other: 'ADMIN' }, { waiting: { me: 'STAFF' } });

  const { stores } = await planAccountDeletion(db, auth, 'me@example.com', {});

  assert.deepEqual(
    stores.map(({ storeId }) => storeId),
    ['b-joined', 'c-applied', 'a-solo'],
  );
});

// 운영자가 확인한 계획과 다른 점포를 지우거나, 점포를 나간 사람에게 위임하면 안 된다
test('계획을 세운 뒤 점포가 바뀌었으면 그 점포를 그대로 두고 멈춘다', async () => {
  await seedStore('shared', { me: 'ADMIN', other: 'STAFF' });
  const delegating = await planAccountDeletion(db, auth, 'me@example.com', {
    shared: { delegateTo: 'other' },
  });
  await seedStore('shared', { me: 'ADMIN' });

  await assert.rejects(deleteAccount(db, auth, delegating), /점포 shared/);
  assert.deepEqual(await memberRoles('shared'), { me: 'ADMIN' });

  const deleting = await planAccountDeletion(db, auth, 'me@example.com', {});
  await seedStore('shared', { me: 'ADMIN', other: 'STAFF' });

  await assert.rejects(deleteAccount(db, auth, deleting), /점포 shared/);
  assert.deepEqual(await memberRoles('shared'), { me: 'ADMIN', other: 'STAFF' });
  // 다시 실행할 수 있도록 로그인 정보는 남아 있다
  assert.deepEqual(await remainingUids(), ['me', 'other']);
});
