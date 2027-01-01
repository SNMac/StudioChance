import assert from 'node:assert/strict';
import { after, before, beforeEach, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  type RulesTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  deleteDoc,
  doc,
  getDoc,
  runTransaction,
  serverTimestamp,
  setDoc,
  Timestamp,
  updateDoc,
} from 'firebase/firestore';

import { createTestEnv } from './helpers.js';

let env: RulesTestEnvironment;

before(async () => {
  env = await createTestEnv('reservations');
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'stores/s1'), {
      name: '테스트 점포',
      memberById: {
        admin1: { role: 'ADMIN' },
        staff1: { role: 'STAFF' },
        viewer1: { role: 'VIEWER' },
      },
    });
    await setDoc(doc(db, 'stores/s1/reservations/r1'), {
      name: '홍길동',
      writerId: 'admin1',
    });
  });
});

test('VIEWER는 예약을 읽을 수 있다', async () => {
  const db = env.authenticatedContext('viewer1').firestore();
  await assertSucceeds(getDoc(doc(db, 'stores/s1/reservations/r1')));
});

test('비멤버는 예약을 읽지 못한다', async () => {
  const db = env.authenticatedContext('outsider').firestore();
  await assertFails(getDoc(doc(db, 'stores/s1/reservations/r1')));
});

test('STAFF는 예약을 쓸 수 있다', async () => {
  const db = env.authenticatedContext('staff1').firestore();
  await assertSucceeds(
    setDoc(doc(db, 'stores/s1/reservations/r2'), {
      name: '김철수',
      writerId: 'staff1',
    }),
  );
});

test('ADMIN은 예약을 쓸 수 있다', async () => {
  const db = env.authenticatedContext('admin1').firestore();
  await assertSucceeds(
    setDoc(doc(db, 'stores/s1/reservations/r4'), {
      name: '박영희',
      writerId: 'admin1',
    }),
  );
});

// 예약 상세에 작성자가 보이므로, 다른 사람이 쓴 것처럼 남길 수 없어야 한다
test('다른 멤버를 작성자로 적어 예약을 등록하지 못한다', async () => {
  const db = env.authenticatedContext('staff1').firestore();
  await assertFails(
    setDoc(doc(db, 'stores/s1/reservations/r2'), {
      name: '김철수',
      writerId: 'admin1',
    }),
  );
});

test('작성자를 적지 않고 예약을 등록하지 못한다', async () => {
  const db = env.authenticatedContext('staff1').firestore();
  await assertFails(
    setDoc(doc(db, 'stores/s1/reservations/r2'), { name: '김철수' }),
  );
});

test('STAFF는 다른 멤버가 작성한 예약의 내용을 고칠 수 있다', async () => {
  const db = env.authenticatedContext('staff1').firestore();
  await assertSucceeds(
    updateDoc(doc(db, 'stores/s1/reservations/r1'), { name: '김철수' }),
  );
});

test('예약을 고치면서 작성자를 자신으로 바꾸지 못한다', async () => {
  const db = env.authenticatedContext('staff1').firestore();
  await assertFails(
    updateDoc(doc(db, 'stores/s1/reservations/r1'), {
      name: '김철수',
      writerId: 'staff1',
    }),
  );
});

test('STAFF는 다른 멤버가 작성한 예약을 지울 수 있다', async () => {
  const db = env.authenticatedContext('staff1').firestore();
  await assertSucceeds(deleteDoc(doc(db, 'stores/s1/reservations/r1')));
});

// 저장됐는데 응답만 받지 못하면 앱은 같은 ID로 다시 저장한다. 앱은 두 시각이 같으면 아무도 고치지
// 않은 예약으로 보고 덮어쓰므로, 서버가 두 시각을 똑같이 기록하는지도 본다
test('STAFF는 방금 만든 예약을 같은 ID로 다시 저장할 수 있다 (createReservation 재시도)', async () => {
  const db = env.authenticatedContext('staff1').firestore();
  const ref = doc(db, 'stores/s1/reservations/new1');
  const create = () =>
    runTransaction(db, async (tx) => {
      const saved = (await tx.get(ref)).data();
      if (saved) assert.ok(saved.createdAt.isEqual(saved.updatedAt));
      tx.set(ref, {
        name: '김철수',
        writerId: 'staff1',
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      });
    });

  await assertSucceeds(create());
  await assertSucceeds(create());
  await assertSucceeds(create());
});

// 옮겼는데 응답만 받지 못하면 앱은 다시 옮긴다. 이미 없는 원래 문서도 읽을 수 있어야 한다.
// 옮긴 사람이 새 점포 예약의 작성자가 된다 (docs/reservation.md)
test('STAFF는 이미 옮긴 예약을 다시 옮길 수 있다 (moveReservation 재시도)', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'stores/s2'), {
      name: '옮길 점포',
      memberById: { staff1: { role: 'STAFF' } },
    });
  });
  const db = env.authenticatedContext('staff1').firestore();
  const from = doc(db, 'stores/s1/reservations/r1');
  const to = doc(db, 'stores/s2/reservations/r1');
  const move = () =>
    runTransaction(db, async (tx) => {
      const fromDoc = await tx.get(from);
      const currentDoc = fromDoc.exists() ? fromDoc : await tx.get(to);
      tx.set(to, { ...currentDoc.data(), writerId: 'staff1' });
      if (fromDoc.exists()) tx.delete(from);
    });

  await assertSucceeds(move());
  await assertSucceeds(move());
});

async function seedScheduledForDeletion(): Promise<void> {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(
      doc(ctx.firestore(), 'stores/s1'),
      { deletedAt: Timestamp.now() },
      { merge: true },
    );
  });
}

test('삭제 예정 점포의 예약은 멤버가 계속 읽을 수 있다 (ADR-0007)', async () => {
  await seedScheduledForDeletion();
  const db = env.authenticatedContext('viewer1').firestore();
  await assertSucceeds(getDoc(doc(db, 'stores/s1/reservations/r1')));
});

test('삭제 예정 점포에는 STAFF도 예약을 추가하지 못한다', async () => {
  await seedScheduledForDeletion();
  const db = env.authenticatedContext('staff1').firestore();
  await assertFails(
    setDoc(doc(db, 'stores/s1/reservations/r2'), {
      name: '김철수',
      writerId: 'staff1',
    }),
  );
});

test('삭제 예정 점포의 예약은 ADMIN도 지우지 못한다', async () => {
  await seedScheduledForDeletion();
  const db = env.authenticatedContext('admin1').firestore();
  await assertFails(deleteDoc(doc(db, 'stores/s1/reservations/r1')));
});

test('VIEWER는 예약을 쓰지 못한다', async () => {
  const db = env.authenticatedContext('viewer1').firestore();
  await assertFails(
    setDoc(doc(db, 'stores/s1/reservations/r3'), {
      name: '김철수',
      writerId: 'viewer1',
    }),
  );
});
