import { after, before, beforeEach, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  type RulesTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  deleteField,
  doc,
  type DocumentData,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  Timestamp,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

import { createTestEnv } from './helpers.js';

let env: RulesTestEnvironment;

const dbOf = (uid: string) => env.authenticatedContext(uid).firestore();

/** [uid]의 가입 신청을 승인 대기 명단에 넣는다 */
async function seedWaiting(uid: string, role: string): Promise<void> {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await updateDoc(doc(ctx.firestore(), 'stores/s1'), {
      [`waitingMemberById.${uid}`]: { role },
    });
  });
}

/** store_data_source.dart의 requestJoin이 점포 문서에 쓰는 모양 */
const requestJoin = (
  uid: string,
  { role = 'STAFF', updatedAt = serverTimestamp() }: { role?: string; updatedAt?: unknown } = {},
) =>
  updateDoc(doc(dbOf(uid), 'stores/s1'), {
    [`waitingMemberById.${uid}`]: { role },
    updatedAt,
  });

/** store_data_source.dart의 createStore처럼 점포 문서와 점포 ID의 표식을 함께 쓴다 (ADR-0013) */
const createStore = (db: ReturnType<typeof dbOf>, store: DocumentData, storeId = 'new1') =>
  writeBatch(db)
    .set(doc(db, `stores/${storeId}`), store)
    .set(doc(db, `storeIds/${storeId}`), {})
    .commit();

before(async () => {
  env = await createTestEnv('stores');
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'stores/s1'), {
      name: '테스트 점포',
      bankAccountNumber: '110-123-456789',
      memberById: {
        admin1: { role: 'ADMIN' },
        staff1: { role: 'STAFF' },
        viewer1: { role: 'VIEWER' },
      },
      waitingMemberById: {},
    });
  });
});

test('멤버는 점포 문서를 읽을 수 있다', async () => {
  const db = dbOf('staff1');
  await assertSucceeds(getDoc(doc(db, 'stores/s1')));
});

test('비로그인은 점포 문서를 읽지 못한다', async () => {
  const db = env.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(db, 'stores/s1')));
});

test('비멤버는 점포 문서를 읽지 못한다', async () => {
  const db = dbOf('outsider');
  await assertFails(getDoc(doc(db, 'stores/s1')));
});

test('비멤버는 초대 코드로 stores를 쿼리하지 못한다 (#13 회귀 가드)', async () => {
  const db = dbOf('outsider');
  await assertFails(
    getDocs(
      query(collection(db, 'stores'), where('inviteInfo.inviteCode', '==', 'AB3D9F')),
    ),
  );
});

test('승인 대기자는 점포 문서를 읽지 못한다', async () => {
  await seedWaiting('pending1', 'STAFF');

  const db = dbOf('pending1');
  await assertFails(getDoc(doc(db, 'stores/s1')));
});

test('ADMIN은 점포를 수정할 수 있다', async () => {
  const db = dbOf('admin1');
  await assertSucceeds(updateDoc(doc(db, 'stores/s1'), { name: '새 이름' }));
});

test('STAFF는 점포를 수정하지 못한다', async () => {
  const db = dbOf('staff1');
  await assertFails(updateDoc(doc(db, 'stores/s1'), { name: '새 이름' }));
});

test('ADMIN이 아니면 점포를 삭제하지 못한다', async () => {
  const db = dbOf('staff1');
  await assertFails(deleteDoc(doc(db, 'stores/s1')));
});

// ─── 초대 코드(inviteInfo): 발급은 issueInviteCode(Admin SDK)만 한다 (ADR-0006) ───

/** [issuedAgoMs] 전에 발급한 초대 코드를 넣는다 */
async function seedInviteInfo(issuedAgoMs = 0) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await updateDoc(doc(ctx.firestore(), 'stores/s1'), {
      inviteInfo: { inviteCode: 'AB3D9F', createdAt: new Date(Date.now() - issuedAgoMs) },
    });
  });
}

test('ADMIN도 inviteInfo에 미래 발급 시각을 쓰지 못한다 (#49)', async () => {
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), {
      inviteInfo: { inviteCode: 'AB3D9F', createdAt: new Date(2099, 0, 1) },
    }),
  );
});

test('ADMIN도 inviteInfo를 직접 발급하지 못한다', async () => {
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), {
      inviteInfo: { inviteCode: 'AB3D9F', createdAt: serverTimestamp() },
    }),
  );
});

test('ADMIN은 inviteInfo가 있는 점포의 다른 필드를 수정할 수 있다', async () => {
  await seedInviteInfo();
  const db = dbOf('admin1');
  await assertSucceeds(updateDoc(doc(db, 'stores/s1'), { name: '새 이름' }));
});

// ─── 삭제 예정 점포 (ADR-0007) ──────────────────────────────────────────

const DAY_MS = 24 * 60 * 60 * 1000;

/** store_data_source.dart의 softDeleteStore와 같은 쓰기 모양 */
function storeDeletion(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    deletedAt: serverTimestamp(),
    expiresAt: Timestamp.fromMillis(Date.now() + 8 * DAY_MS),
    updatedAt: serverTimestamp(),
    inviteInfo: null,
    waitingMemberById: {},
    ...overrides,
  };
}

/** store_data_source.dart의 restoreStore와 같은 쓰기 모양 */
function storeRestore(): Record<string, unknown> {
  return {
    deletedAt: deleteField(),
    expiresAt: deleteField(),
    updatedAt: serverTimestamp(),
  };
}

/** [deletedAgoMs] 전에 삭제된 삭제 예정 점포로 만든다 */
async function seedScheduledForDeletion(deletedAgoMs = DAY_MS): Promise<void> {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(
      doc(ctx.firestore(), 'stores/s1'),
      {
        deletedAt: Timestamp.fromMillis(Date.now() - deletedAgoMs),
        expiresAt: Timestamp.fromMillis(Date.now() - deletedAgoMs + 8 * DAY_MS),
        inviteInfo: null,
      },
      { merge: true },
    );
  });
}

test('softDeleteStore 쓰기 모양으로 ADMIN이 점포를 삭제할 수 있다', async () => {
  await seedInviteInfo();
  await seedWaiting('pending1', 'STAFF');
  const db = dbOf('admin1');
  await assertSucceeds(updateDoc(doc(db, 'stores/s1'), storeDeletion()));
});

test('STAFF는 점포를 삭제하지 못한다', async () => {
  const db = dbOf('staff1');
  await assertFails(updateDoc(doc(db, 'stores/s1'), storeDeletion()));
});

test('점포 삭제 시각을 서버 시각이 아닌 값으로 쓰면 거부된다', async () => {
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(
      doc(db, 'stores/s1'),
      storeDeletion({ deletedAt: Timestamp.fromMillis(Date.now() - 30 * DAY_MS) }),
    ),
  );
});

test('만료 시각이 7일보다 이르면 거부된다 (TTL이 기한 전에 지우지 않게)', async () => {
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(
      doc(db, 'stores/s1'),
      storeDeletion({ expiresAt: Timestamp.fromMillis(Date.now() + 6 * DAY_MS) }),
    ),
  );
});

test('만료 시각이 9일보다 늦으면 거부된다', async () => {
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(
      doc(db, 'stores/s1'),
      storeDeletion({ expiresAt: Timestamp.fromMillis(Date.now() + 30 * DAY_MS) }),
    ),
  );
});

test('점포 삭제 때 승인 대기 신청을 남기면 거부된다', async () => {
  await seedWaiting('pending1', 'STAFF');
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(
      doc(db, 'stores/s1'),
      storeDeletion({ waitingMemberById: { pending1: { role: 'STAFF' } } }),
    ),
  );
});

test('점포 삭제 때 초대 코드를 남기면 거부된다', async () => {
  await seedInviteInfo();
  const db = dbOf('admin1');
  const { inviteInfo: _, ...withoutInviteInfo } = storeDeletion();
  await assertFails(updateDoc(doc(db, 'stores/s1'), withoutInviteInfo));
});

test('점포 삭제와 함께 멤버를 바꾸면 거부된다', async () => {
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(
      doc(db, 'stores/s1'),
      storeDeletion({ 'memberById.staff1': deleteField() }),
    ),
  );
});

test('일반 수정으로 삭제 표시 필드를 쓰면 거부된다', async () => {
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), {
      name: '새 이름',
      expiresAt: Timestamp.fromMillis(Date.now() + DAY_MS),
    }),
  );
});

test('이미 삭제 예정인 점포를 다시 삭제하지 못한다', async () => {
  await seedScheduledForDeletion();
  const db = dbOf('admin1');
  await assertFails(updateDoc(doc(db, 'stores/s1'), storeDeletion()));
});

test('삭제 예정 점포는 멤버가 계속 읽을 수 있다', async () => {
  await seedScheduledForDeletion();
  const db = dbOf('viewer1');
  await assertSucceeds(getDoc(doc(db, 'stores/s1')));
});

test('삭제 예정 점포는 ADMIN도 점포 정보를 수정하지 못한다', async () => {
  await seedScheduledForDeletion();
  const db = dbOf('admin1');
  await assertFails(updateDoc(doc(db, 'stores/s1'), { name: '새 이름' }));
});

test('삭제 예정 점포는 ADMIN도 멤버 역할을 바꾸지 못한다', async () => {
  await seedScheduledForDeletion();
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), { 'memberById.staff1.role': 'VIEWER' }),
  );
});

test('삭제 예정 점포에는 가입 신청을 하지 못한다', async () => {
  await seedScheduledForDeletion();
  // 초대 코드가 없어서 거부된 것이 아님을 보려고 일부러 남긴다
  await seedInviteInfo();
  await assertFails(requestJoin('outsider'));
});

test('삭제 예정 점포에서도 스태프는 나갈 수 있다', async () => {
  await seedScheduledForDeletion();
  const db = dbOf('staff1');
  await assertSucceeds(
    updateDoc(doc(db, 'stores/s1'), {
      'memberById.staff1': deleteField(),
      updatedAt: serverTimestamp(),
    }),
  );
});

test('ADMIN은 기한 안에 점포를 복구할 수 있다', async () => {
  await seedScheduledForDeletion(6 * DAY_MS);
  const db = dbOf('admin1');
  await assertSucceeds(updateDoc(doc(db, 'stores/s1'), storeRestore()));
});

test('기한이 지나면 TTL이 지우기 전이라도 복구하지 못한다', async () => {
  await seedScheduledForDeletion(7 * DAY_MS + 60 * 1000);
  const db = dbOf('admin1');
  await assertFails(updateDoc(doc(db, 'stores/s1'), storeRestore()));
});

test('STAFF는 점포를 복구하지 못한다', async () => {
  await seedScheduledForDeletion();
  const db = dbOf('staff1');
  await assertFails(updateDoc(doc(db, 'stores/s1'), storeRestore()));
});

test('복구하면서 다른 필드를 바꾸면 거부된다', async () => {
  await seedScheduledForDeletion();
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), { ...storeRestore(), name: '새 이름' }),
  );
});

test('복구하면서 만료 시각만 남기면 거부된다', async () => {
  await seedScheduledForDeletion();
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), {
      deletedAt: deleteField(),
      updatedAt: serverTimestamp(),
    }),
  );
});

test('ADMIN은 삭제 예정 점포를 영구 삭제할 수 있다', async () => {
  await seedScheduledForDeletion();
  const db = dbOf('admin1');
  await assertSucceeds(deleteDoc(doc(db, 'stores/s1')));
});

test('STAFF는 삭제 예정 점포를 영구 삭제하지 못한다', async () => {
  await seedScheduledForDeletion();
  const db = dbOf('staff1');
  await assertFails(deleteDoc(doc(db, 'stores/s1')));
});

test('inviteInfo를 넣어 점포를 만들면 거부된다', async () => {
  const db = dbOf('creator1');
  await assertFails(
    createStore(db, {
      name: '새 점포',
      memberById: { creator1: { role: 'ADMIN' } },
      inviteInfo: { inviteCode: 'AB3D9F', createdAt: new Date(2099, 0, 1) },
    }),
  );
});

// createStore는 inviteInfo를 null로 저장한다
test('inviteInfo가 null이면 점포를 만들 수 있다', async () => {
  const db = dbOf('creator1');
  await assertSucceeds(
    createStore(db, {
      name: '새 점포',
      memberById: { creator1: { role: 'ADMIN' } },
      inviteInfo: null,
    }),
  );
});

// 저장됐는데 응답만 받지 못하면 앱은 같은 ID로 다시 저장한다. 두 번째 쓰기는 수정으로 판정된다
test('방금 만든 점포를 같은 ID로 다시 저장할 수 있다 (createStore 재시도)', async () => {
  const db = dbOf('creator1');
  const saveStore = (name: string) =>
    writeBatch(db)
      .set(doc(db, 'stores/new1'), {
        name,
        memberById: { creator1: { role: 'ADMIN' } },
        waitingMemberById: {},
        inviteInfo: null,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      })
      .set(doc(db, 'storeIds/new1'), {})
      .set(doc(db, 'users/creator1/storeInfos/new1'), {
        name,
        role: 'ADMIN',
        color: 'RED',
        memo: '',
        updatedAt: serverTimestamp(),
      })
      .commit();

  await assertSucceeds(saveStore('새 점포'));
  await assertSucceeds(saveStore('바꾼 이름'));
});

test('비멤버는 waitingMemberById에 자기 항목을 추가할 수 있다 (가입 신청)', async () => {
  await seedInviteInfo();
  await assertSucceeds(requestJoin('applicant1'));
});

test('가입 신청자가 남의 항목을 추가하면 거부된다', async () => {
  await seedInviteInfo();
  await seedWaiting('applicant1', 'STAFF');
  const db = dbOf('applicant1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), {
      'waitingMemberById.someoneElse': { role: 'ADMIN' },
      updatedAt: serverTimestamp(),
    }),
  );
});

test('가입 신청과 함께 다른 필드를 바꾸면 거부된다', async () => {
  await seedInviteInfo();
  const db = dbOf('applicant1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), {
      'waitingMemberById.applicant1': { role: 'STAFF' },
      bankAccountNumber: '탈취',
      updatedAt: serverTimestamp(),
    }),
  );
});

test('생성자를 ADMIN으로 포함한 문서 생성은 성공한다', async () => {
  const db = dbOf('creator1');
  await assertSucceeds(
    createStore(db, {
      name: '새 점포',
      memberById: { creator1: { role: 'ADMIN' } },
    }),
  );
});

test('memberById에 자신이 없으면 점포 생성이 거부된다', async () => {
  const db = dbOf('creator1');
  await assertFails(
    createStore(db, {
      name: '새 점포',
      memberById: { someoneElse: { role: 'ADMIN' } },
    }),
  );
});

test('자신이 있지만 role이 ADMIN이 아니면 점포 생성이 거부된다', async () => {
  const db = dbOf('creator1');
  await assertFails(
    createStore(db, {
      name: '새 점포',
      memberById: { creator1: { role: 'STAFF' } },
    }),
  );
});

test('memberById 필드가 없으면 점포 생성이 거부된다', async () => {
  const db = dbOf('creator1');
  await assertFails(
    createStore(db, { name: '새 점포' }),
  );
});

test('타인을 함께 멤버로 넣으면 역할과 무관하게 거부된다', async () => {
  const db = dbOf('creator1');
  await assertFails(
    createStore(db, {
      name: '새 점포',
      memberById: {
        creator1: { role: 'ADMIN' },
        other: { role: 'STAFF' },
      },
    }),
  );
  await assertFails(
    createStore(db, {
      name: '새 점포',
      memberById: {
        creator1: { role: 'ADMIN' },
        other: { role: 'ADMIN' },
      },
    }),
  );
});

test('비로그인 사용자는 점포를 만들지 못한다', async () => {
  const db = env.unauthenticatedContext().firestore();
  await assertFails(
    createStore(db, {
      name: '새 점포',
      memberById: { creator1: { role: 'ADMIN' } },
    }),
  );
});

// ─── 점포 ID의 표식 (ADR-0013) ─────────────────────────────────────────

const newStore = (uid: string) => ({
  name: '새 점포',
  memberById: { [uid]: { role: 'ADMIN' } },
});

/** 점포 문서만 지워지고 cascadeStoreDelete가 아직 정리하지 않은 상태. 예약과 표식이 남아 있다 */
async function seedDeletedStoreWithReservation(): Promise<void> {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'storeIds/s1'), {});
    await setDoc(doc(db, 'stores/s1/reservations/r1'), { name: '홍길동', writerId: 'admin1' });
    await deleteDoc(doc(db, 'stores/s1'));
  });
}

test('예약이 남은 지워진 점포의 ID로 점포를 다시 만들어 예약을 읽지 못한다', async () => {
  await seedDeletedStoreWithReservation();
  const db = dbOf('outsider');

  await assertFails(setDoc(doc(db, 'stores/s1'), newStore('outsider')));
  await assertFails(createStore(db, newStore('outsider'), 's1'));
  await assertFails(getDoc(doc(db, 'stores/s1/reservations/r1')));
});

test('지워진 점포의 표식을 지우고 다시 만들지 못한다', async () => {
  await seedDeletedStoreWithReservation();
  const db = dbOf('outsider');

  await assertFails(deleteDoc(doc(db, 'storeIds/s1')));
  await assertFails(
    writeBatch(db)
      .delete(doc(db, 'storeIds/s1'))
      .set(doc(db, 'stores/s1'), newStore('outsider'))
      .commit(),
  );
});

test('정리가 끝나 표식이 지워진 ID로는 점포를 다시 만들 수 있다', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await deleteDoc(doc(ctx.firestore(), 'stores/s1'));
  });
  await assertSucceeds(createStore(dbOf('outsider'), newStore('outsider'), 's1'));
});

test('표식 없이 점포만 만들면 거부된다', async () => {
  const db = dbOf('creator1');
  await assertFails(setDoc(doc(db, 'stores/new1'), newStore('creator1')));
});

test('점포 없이 표식만 만들면 거부된다', async () => {
  const db = dbOf('creator1');
  await assertFails(setDoc(doc(db, 'storeIds/new1'), {}));
});

test('이미 있는 점포의 ID로 표식을 만들지 못한다', async () => {
  // 표식을 쓰기 전에 만든 점포에는 표식이 없다
  for (const uid of ['outsider', 'admin1']) {
    await assertFails(setDoc(doc(dbOf(uid), 'storeIds/s1'), {}));
  }
});

test('표식에 내용을 담으면 점포를 만들지 못한다', async () => {
  const db = dbOf('creator1');
  await assertFails(
    writeBatch(db)
      .set(doc(db, 'stores/new1'), newStore('creator1'))
      .set(doc(db, 'storeIds/new1'), { uid: 'creator1' })
      .commit(),
  );
});

test('점포의 관리자도 표식을 읽거나 지우거나 내용을 담지 못한다', async () => {
  const db = dbOf('creator1');
  await assertSucceeds(createStore(db, newStore('creator1')));

  await assertFails(getDoc(doc(db, 'storeIds/new1')));
  await assertFails(getDocs(collection(db, 'storeIds')));
  await assertFails(deleteDoc(doc(db, 'storeIds/new1')));
  await assertFails(updateDoc(doc(db, 'storeIds/new1'), { memo: '내용' }));
});

test('관리자가 아니면 표식을 빈 문서로도 다시 쓰지 못한다', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'storeIds/s1'), {});
  });
  for (const uid of ['outsider', 'staff1']) {
    await assertFails(setDoc(doc(dbOf(uid), 'storeIds/s1'), {}));
  }
  await assertFails(setDoc(doc(env.unauthenticatedContext().firestore(), 'storeIds/s1'), {}));
});

// ─── 관리자 1명 불변식 (ADR-0004) ─────────────────────────────────────

test('ADMIN은 승인 대기자를 STAFF로 승인할 수 있다', async () => {
  await seedWaiting('pending1', 'STAFF');
  const db = dbOf('admin1');
  await assertSucceeds(
    updateDoc(doc(db, 'stores/s1'), {
      'waitingMemberById.pending1': deleteField(),
      'memberById.pending1': { role: 'STAFF' },
      updatedAt: new Date(),
    }),
  );
});

test('ADMIN도 가입 신청하지 않은 사용자를 멤버로 추가하지 못한다', async () => {
  const ref = doc(dbOf('admin1'), 'stores/s1');
  await assertFails(updateDoc(ref, { 'memberById.outsider': { role: 'STAFF' } }));
  // 관리자 수를 1명으로 맞춰도 마찬가지다
  await assertFails(
    updateDoc(ref, {
      'memberById.admin1.role': 'STAFF',
      'memberById.outsider': { role: 'ADMIN' },
    }),
  );
});

test('ADMIN은 승인 대기 명단에 다른 사용자를 넣지 못한다', async () => {
  // 넣을 수 있으면 이어서 승인해 신청하지 않은 사용자를 멤버로 만들 수 있다
  const ref = doc(dbOf('admin1'), 'stores/s1');
  await assertFails(updateDoc(ref, { 'waitingMemberById.outsider': { role: 'STAFF' } }));
  await assertFails(
    updateDoc(ref, {
      'waitingMemberById.outsider': { role: 'STAFF' },
      'memberById.outsider': { role: 'STAFF' },
    }),
  );
});

test('승인 대기자가 있는 점포는 만들지 못한다', async () => {
  const db = dbOf('creator');
  await assertFails(
    createStore(db, {
      name: '새 점포',
      memberById: { creator: { role: 'ADMIN' } },
      waitingMemberById: { outsider: { role: 'STAFF' } },
    }),
  );
});

test('승인 대기 명단 필드가 없는 점포도 ADMIN이 수정할 수 있다', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await updateDoc(doc(ctx.firestore(), 'stores/s1'), { waitingMemberById: deleteField() });
  });
  const ref = doc(dbOf('admin1'), 'stores/s1');
  await assertSucceeds(updateDoc(ref, { name: '바뀐 이름' }));
  await assertFails(updateDoc(ref, { 'memberById.outsider': { role: 'STAFF' } }));
});

test('승인하면서 승인 대기 항목을 남기면 거부된다', async () => {
  // 남으면 멤버에서 빠진 뒤에도 새 신청 없이 다시 넣을 수 있고, 본인은 점포에서 나가지 못한다
  await seedWaiting('pending1', 'STAFF');
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), { 'memberById.pending1': { role: 'STAFF' } }),
  );
});

test('ADMIN으로 승인하면 관리자가 2명이 되어 거부된다', async () => {
  await seedWaiting('pending1', 'STAFF');
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), {
      'waitingMemberById.pending1': deleteField(),
      'memberById.pending1': { role: 'ADMIN' },
      updatedAt: new Date(),
    }),
  );
});

test('다른 멤버를 ADMIN으로 올리면 거부된다', async () => {
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), { 'memberById.staff1.role': 'ADMIN' }),
  );
});

test('관리자가 자신을 강등하면 관리자가 없어져 거부된다', async () => {
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), { 'memberById.admin1.role': 'STAFF' }),
  );
});

test('관리자가 자신을 추방하면 거부된다', async () => {
  const db = dbOf('admin1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), { 'memberById.admin1': deleteField() }),
  );
});

test('관리자는 다른 멤버를 추방할 수 있다', async () => {
  const db = dbOf('admin1');
  await assertSucceeds(
    updateDoc(doc(db, 'stores/s1'), { 'memberById.staff1': deleteField() }),
  );
});

test('관리자는 스태프 역할을 뷰어로 바꿀 수 있다', async () => {
  const db = dbOf('admin1');
  await assertSucceeds(
    updateDoc(doc(db, 'stores/s1'), { 'memberById.staff1.role': 'VIEWER' }),
  );
});

test('관리자 위임: 자신을 STAFF로, 대상을 ADMIN으로 한 번에 바꾸면 성공한다', async () => {
  const db = dbOf('admin1');
  await assertSucceeds(
    updateDoc(doc(db, 'stores/s1'), {
      'memberById.admin1.role': 'STAFF',
      'memberById.staff1.role': 'ADMIN',
      updatedAt: new Date(),
    }),
  );
});

test('위임 후 이전 관리자는 더 이상 점포를 수정하지 못한다', async () => {
  const adminDb = dbOf('admin1');
  await assertSucceeds(
    updateDoc(doc(adminDb, 'stores/s1'), {
      'memberById.admin1.role': 'VIEWER',
      'memberById.staff1.role': 'ADMIN',
    }),
  );
  await assertFails(updateDoc(doc(adminDb, 'stores/s1'), { name: '새 이름' }));

  const newAdminDb = dbOf('staff1');
  await assertSucceeds(updateDoc(doc(newAdminDb, 'stores/s1'), { name: '새 이름' }));
});

test('위임하면서 이전 관리자를 관리자 수에 세지 않는 모양으로 남기면 거부된다', async () => {
  const ref = doc(dbOf('admin1'), 'stores/s1');
  await assertFails(
    updateDoc(ref, {
      'memberById.admin1': { role: 'ADMIN', extra: 1 },
      'memberById.staff1.role': 'ADMIN',
    }),
  );
});

test('멤버 값이 {role} 하나가 아니면 거부된다 (ADR-0004 전제 고정)', async () => {
  const ref = doc(dbOf('admin1'), 'stores/s1');
  await assertFails(updateDoc(ref, { 'memberById.staff1': { role: 'STAFF', extra: 1 } }));
  await assertFails(updateDoc(ref, { 'memberById.staff1': { role: 'OWNER' } }));

  // 이미 저장된 값이 그래도 멤버와 관계없는 수정까지 거부된다
  await env.withSecurityRulesDisabled(async (ctx) => {
    await updateDoc(doc(ctx.firestore(), 'stores/s1'), {
      'memberById.admin1': { role: 'ADMIN', joinedAt: new Date() },
    });
  });
  await assertFails(updateDoc(ref, { name: '새 이름' }));
});

// ─── 가입 신청·신청 취소 ──────────────────────────────────────────────

test('ADMIN 역할로 가입 신청하면 거부된다', async () => {
  await seedInviteInfo();
  await assertFails(requestJoin('applicant1', { role: 'ADMIN' }));
});

test('뷰어 역할로 가입 신청할 수 있다', async () => {
  await seedInviteInfo();
  await assertSucceeds(requestJoin('applicant1', { role: 'VIEWER' }));
});

// 앱이 읽지 못하는 값이 하나라도 있으면 점포 문서 전체를 읽지 못해, 그 점포의 모든 멤버가
// 점포를 열 수 없다
for (const [description, value] of [
  ['없는 역할', { role: 'OWNER' }],
  ['역할 없음', { role: 'NONE' }],
  ['문자열이 아닌 역할', { role: 1 }],
  ['role이 없는 값', {}],
  ['맵이 아닌 값', 'STAFF'],
  ['다른 필드를 더한 값', { role: 'STAFF', memo: '추가' }],
] as const) {
  test(`스태프·뷰어가 아닌 값으로 가입 신청하면 거부된다: ${description}`, async () => {
    await seedInviteInfo();
    const db = dbOf('applicant1');
    await assertFails(
      updateDoc(doc(db, 'stores/s1'), {
        'waitingMemberById.applicant1': value,
        updatedAt: serverTimestamp(),
      }),
    );
  });
}

test('승인 대기자도 자기 신청을 스태프·뷰어가 아닌 값으로 바꾸지 못한다', async () => {
  await seedInviteInfo();
  await seedWaiting('pending1', 'STAFF');
  const db = dbOf('pending1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), {
      'waitingMemberById.pending1': { role: 'OWNER' },
      updatedAt: serverTimestamp(),
    }),
  );
});

test('이미 멤버인 사람은 가입 신청을 추가하지 못한다', async () => {
  await seedInviteInfo();
  await assertFails(requestJoin('staff1', { role: 'VIEWER' }));
});

test('승인 대기자는 자기 가입 신청을 취소할 수 있다', async () => {
  await seedWaiting('pending1', 'STAFF');
  const db = dbOf('pending1');
  await assertSucceeds(
    updateDoc(doc(db, 'stores/s1'), {
      'waitingMemberById.pending1': deleteField(),
      updatedAt: serverTimestamp(),
    }),
  );
});

test('남의 가입 신청은 취소하지 못한다', async () => {
  await seedInviteInfo();
  await seedWaiting('pending1', 'STAFF');
  await seedWaiting('pending2', 'STAFF');
  const db = dbOf('pending2');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), {
      'waitingMemberById.pending1': deleteField(),
      updatedAt: serverTimestamp(),
    }),
  );
});

// 응답을 받지 못하면 앱은 같은 신청을 다시 보낸다
test('이미 신청한 사람은 같은 값으로 다시 신청할 수 있다 (requestJoin 재시도)', async () => {
  await seedInviteInfo();
  await assertSucceeds(requestJoin('applicant1'));
  await assertSucceeds(requestJoin('applicant1'));
});

// 점포 문서가 수정될 때마다 notifyOnStoreUpdate가 실행되므로, 점포 ID만 아는 사람이 쓰기를
// 되풀이하지 못하게 한다
test('가입을 신청하지 않은 사람은 점포의 수정 시각만 바꾸지 못한다', async () => {
  await seedInviteInfo();
  await assertFails(updateDoc(doc(dbOf('outsider'), 'stores/s1'), { updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(dbOf('staff1'), 'stores/s1'), { updatedAt: serverTimestamp() }));
});

// 점포 ID만 아는 사람(추방된 전 멤버 등)이 신청을 되풀이해 관리자에게 알림을 보내지 못하게 한다
const MINUTE_MS = 60 * 1000;

test('초대 코드가 없는 점포에는 가입 신청을 하지 못한다', async () => {
  await assertFails(requestJoin('applicant1'));

  await env.withSecurityRulesDisabled(async (ctx) => {
    await updateDoc(doc(ctx.firestore(), 'stores/s1'), { inviteInfo: null });
  });
  await assertFails(requestJoin('applicant1'));
});

test('초대 코드가 만료되기 전까지만 가입 신청을 할 수 있다', async () => {
  await seedInviteInfo(15 * MINUTE_MS + 1000);
  await assertFails(requestJoin('applicant1'));

  await seedInviteInfo(14 * MINUTE_MS);
  await assertSucceeds(requestJoin('applicant1'));
});

for (const [description, inviteInfo] of [
  ['없음', { inviteCode: 'AB3D9F' }],
  ['시각이 아닌 값', { inviteCode: 'AB3D9F', createdAt: '2099-01-01' }],
] as const) {
  test(`초대 코드의 발급 시각을 알 수 없으면 가입 신청을 하지 못한다: ${description}`, async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await updateDoc(doc(ctx.firestore(), 'stores/s1'), { inviteInfo });
    });
    await assertFails(requestJoin('applicant1'));
  });
}

test('초대 코드가 만료된 뒤에도 가입 신청은 취소할 수 있다', async () => {
  await seedInviteInfo(DAY_MS);
  await seedWaiting('pending1', 'STAFF');
  await assertSucceeds(removeSelf(dbOf('pending1'), 'pending1'));
});

// ─── 멤버가 아닌 사람도 쓸 수 있는 updatedAt ───────────────────────────

for (const [description, updatedAt] of [
  ['문자열', '어제'],
  ['과거 시각', new Date(2020, 0, 1)],
] as const) {
  test(`가입 신청·신청 취소·나가기에서 수정 시각을 임의 값으로 쓰면 거부된다: ${description}`, async () => {
    await seedInviteInfo();
    await seedWaiting('pending1', 'STAFF');
    await assertFails(requestJoin('applicant1', { updatedAt }));
    await assertFails(removeSelf(dbOf('pending1'), 'pending1', updatedAt));
    await assertFails(removeSelf(dbOf('staff1'), 'staff1', updatedAt));
  });

  test(`승인 대기자는 점포의 수정 시각만 임의 값으로 바꾸지 못한다: ${description}`, async () => {
    await seedInviteInfo();
    await seedWaiting('pending1', 'STAFF');
    await assertFails(updateDoc(doc(dbOf('pending1'), 'stores/s1'), { updatedAt }));
  });
}

// ─── 점포 나가기 ──────────────────────────────────────────────────────

test('스태프는 점포를 나갈 수 있다', async () => {
  const db = dbOf('staff1');
  await assertSucceeds(
    updateDoc(doc(db, 'stores/s1'), {
      'memberById.staff1': deleteField(),
      updatedAt: serverTimestamp(),
    }),
  );
});

test('뷰어는 점포를 나갈 수 있다', async () => {
  const db = dbOf('viewer1');
  await assertSucceeds(
    updateDoc(doc(db, 'stores/s1'), { 'memberById.viewer1': deleteField() }),
  );
});

test('멤버는 다른 멤버를 내보내지 못한다', async () => {
  const db = dbOf('staff1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), { 'memberById.viewer1': deleteField() }),
  );
});

test('나가면서 다른 필드를 바꾸면 거부된다', async () => {
  const db = dbOf('staff1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), {
      'memberById.staff1': deleteField(),
      name: '탈취',
    }),
  );
});

test('멤버는 나가기 규칙으로 자기 역할을 바꾸지 못한다', async () => {
  const db = dbOf('staff1');
  await assertFails(
    updateDoc(doc(db, 'stores/s1'), { 'memberById.staff1.role': 'ADMIN' }),
  );
});

// 앱의 나가기·신청 취소는 removeMember의 쓰기 모양을 그대로 쓴다
// (memberById·waitingMemberById의 본인 키를 함께 삭제). 없는 키 삭제는 맵을 바꾸지
// 않으므로 각 본인 규칙을 통과해야 한다 — store_data_source.dart의 removeMember 참고
test('removeMember 쓰기 모양으로 스태프가 나갈 수 있다', async () => {
  const db = dbOf('staff1');
  await assertSucceeds(
    updateDoc(doc(db, 'stores/s1'), {
      'memberById.staff1': deleteField(),
      'waitingMemberById.staff1': deleteField(),
      updatedAt: serverTimestamp(),
    }),
  );
});

test('removeMember 쓰기 모양으로 승인 대기자가 신청을 취소할 수 있다', async () => {
  await seedWaiting('pending1', 'STAFF');
  const db = dbOf('pending1');
  await assertSucceeds(
    updateDoc(doc(db, 'stores/s1'), {
      'memberById.pending1': deleteField(),
      'waitingMemberById.pending1': deleteField(),
      updatedAt: serverTimestamp(),
    }),
  );
});

// 앱의 removeMember는 나가기가 거부됐을 때 점포를 읽는 것까지 거부되면 점포가 없어졌거나 이미
// 빠졌다고 보고 본인의 점포 항목만 지운다. 아래 세 테스트가 그 판단의 전제를 고정한다
const removeSelf = (
  db: ReturnType<typeof dbOf>,
  uid: string,
  updatedAt: unknown = serverTimestamp(),
) =>
  updateDoc(doc(db, 'stores/s1'), {
    [`memberById.${uid}`]: deleteField(),
    [`waitingMemberById.${uid}`]: deleteField(),
    updatedAt,
  });

test('점포가 없어지면 나가기와 점포 읽기가 거부되고 본인의 점포 항목은 지울 수 있다', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'users/staff1/storeInfos/s1'), { name: '테스트 점포' });
    await deleteDoc(doc(ctx.firestore(), 'stores/s1'));
  });
  const db = dbOf('staff1');

  await assertFails(removeSelf(db, 'staff1'));
  await assertFails(getDoc(doc(db, 'stores/s1')));
  await assertSucceeds(deleteDoc(doc(db, 'users/staff1/storeInfos/s1')));
});

test('이미 멤버에서 빠진 사람은 나가기와 점포 읽기가 거부되고 본인의 점포 항목은 지울 수 있다', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'users/outsider/storeInfos/s1'), { name: '테스트 점포' });
  });
  const db = dbOf('outsider');

  await assertFails(removeSelf(db, 'outsider'));
  await assertFails(getDoc(doc(db, 'stores/s1')));
  await assertSucceeds(deleteDoc(doc(db, 'users/outsider/storeInfos/s1')));
});

test('관리자는 나가기가 거부되지만 점포를 읽을 수 있다', async () => {
  const db = dbOf('admin1');
  await assertFails(removeSelf(db, 'admin1'));
  await assertSucceeds(getDoc(doc(db, 'stores/s1')));
});
