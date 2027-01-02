import assert from 'node:assert/strict';
import { test } from 'node:test';

import {
  cleanUpDeletedStore,
  clearStoreInfos,
  deleteStoreSubcollections,
} from '../stores/cascade_store_delete.js';
import { setUpFirestore } from './helpers.js';

// 이미 지워진 점포 문서에 recursiveDelete를 해도 서브컬렉션이 지워지는지 실제 Firestore 동작으로 확인한다.
// TTL은 에뮬레이터가 지원하지 않으므로 TTL 삭제가 트리거를 일으키는지는 dev에서 확인한다
// (docs/operations.md).

const db = setUpFirestore('cascade-store', ['stores', 'storeIds', 'users']);

test('지워진 점포의 예약이 모두 지워진다', async () => {
  await db.doc('stores/s1').set({ name: '점포' });
  await db.doc('stores/s1/reservations/r1').set({ writerId: 'u1' });
  await db.doc('stores/s1/reservations/r2').set({ writerId: 'u1' });
  // TTL이 점포 문서를 지운 뒤 트리거가 실행되는 순서를 재현한다
  await db.doc('stores/s1').delete();

  await deleteStoreSubcollections(db, db.doc('stores/s1'));

  const remaining = await db.collection('stores/s1/reservations').get();
  assert.equal(remaining.size, 0);
});

test('예약이 아닌 서브컬렉션도 지워진다', async () => {
  // 서브컬렉션을 이름으로 고르지 않는다는 전제. 예약만 지우도록 바뀌면 여기서 걸린다
  await db.doc('stores/s1/someFutureCollection/d1').set({ value: 1 });
  await db.doc('stores/s1').delete();

  await deleteStoreSubcollections(db, db.doc('stores/s1'));

  assert.deepEqual(await db.doc('stores/s1').listCollections(), []);
});

test('다른 점포의 예약은 남는다', async () => {
  await db.doc('stores/s1/reservations/r1').set({ writerId: 'u1' });
  await db.doc('stores/s2').set({ name: '다른 점포' });
  await db.doc('stores/s2/reservations/r2').set({ writerId: 'u1' });

  await deleteStoreSubcollections(db, db.doc('stores/s1'));

  const other = await db.collection('stores/s2/reservations').get();
  assert.deepEqual(
    other.docs.map((doc) => doc.id),
    ['r2'],
  );
  assert.equal((await db.doc('stores/s2').get()).exists, true);
});

test('멤버의 지워진 점포 항목만 지우고 다른 점포 항목은 남긴다', async () => {
  await db.doc('users/u1/storeInfos/s1').set({ name: '점포', role: 'STAFF' });
  await db.doc('users/u1/storeInfos/s2').set({ name: '다른 점포', role: 'ADMIN' });

  await clearStoreInfos(db, 's1', ['u1']);

  const remaining = await db.collection('users/u1/storeInfos').get();
  assert.deepEqual(
    remaining.docs.map((doc) => doc.id),
    ['s2'],
  );
});

test('점포 항목이 없는 멤버가 있어도 실패하지 않는다', async () => {
  // 정리된 삭제 계정이나 이미 나간 멤버
  await clearStoreInfos(db, 's1', ['missing']);

  assert.equal((await db.doc('users/missing').get()).exists, false);
});

// ─── 점포 ID의 표식 (ADR-0013) ───────────────────────────────────────

/** 점포 문서만 지워지고 예약·멤버의 점포 항목·표식이 남은 상태 */
async function seedDeletedStore(): Promise<void> {
  await db.doc('stores/s1/reservations/r1').set({ writerId: 'u1' });
  await db.doc('users/u1/storeInfos/s1').set({ name: '점포', role: 'STAFF' });
  await db.doc('storeIds/s1').set({});
}

const exists = async (path: string) => (await db.doc(path).get()).exists;

test('정리를 마치면 예약·멤버의 점포 항목과 함께 표식도 지워진다', async () => {
  await seedDeletedStore();
  await db.doc('storeIds/s2').set({});

  await cleanUpDeletedStore(db, 's1', ['u1']);

  assert.equal(await exists('stores/s1/reservations/r1'), false);
  assert.equal(await exists('users/u1/storeInfos/s1'), false);
  assert.equal(await exists('storeIds/s1'), false);
  assert.equal(await exists('storeIds/s2'), true, '다른 점포의 표식은 남는다');
});

test('표식이 없는 점포도 실패 없이 정리된다', async () => {
  await seedDeletedStore();
  await db.doc('storeIds/s1').delete();

  await cleanUpDeletedStore(db, 's1', ['u1']);

  assert.equal(await exists('stores/s1/reservations/r1'), false);
});

// 표식이 먼저 지워지면 예약이 남은 채로 같은 ID의 점포를 다시 만들 수 있다
test('예약을 지우지 못하면 표식을 남기고 실패한다', async (t) => {
  await seedDeletedStore();
  t.mock.method(db, 'recursiveDelete', async () => {
    throw new Error('예약 삭제 실패');
  });

  await assert.rejects(cleanUpDeletedStore(db, 's1', ['u1']), /예약 삭제 실패/);

  assert.equal(await exists('storeIds/s1'), true);
});

test('멤버의 점포 항목을 지우지 못하면 표식을 남기고 실패하고, 다시 실행하면 마저 지운다', async () => {
  await seedDeletedStore();

  // 빈 uid는 문서 경로를 만들 수 없어 실패한다
  await assert.rejects(cleanUpDeletedStore(db, 's1', ['u1', '']));
  assert.equal(await exists('storeIds/s1'), true);

  await cleanUpDeletedStore(db, 's1', ['u1']);
  assert.equal(await exists('storeIds/s1'), false);
});
