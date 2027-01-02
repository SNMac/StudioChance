import { after, before, beforeEach, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  type RulesTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  arrayUnion,
  collection,
  deleteDoc,
  deleteField,
  doc,
  getDoc,
  getDocs,
  query,
  runTransaction,
  serverTimestamp,
  setDoc,
  Timestamp,
  updateDoc,
  where,
} from 'firebase/firestore';

import { createTestEnv } from './helpers.js';

let env: RulesTestEnvironment;

/** Rules가 문서 하나를 몇 번이고 다시 읽어도 한도에 걸리지 않는지 볼 만큼 큰 점포 */
const MANY_STAFF = Array.from({ length: 25 }, (_, index) => `many-staff-${index}`);

const DAY_MILLIS = 24 * 60 * 60 * 1000;

const account = { email: 'hong@example.com', name: '홍길동', authProviders: ['google.com'] };

const storeInfo = (role: string, extra: Record<string, unknown> = {}) => ({
  name: '테스트 점포',
  role,
  color: 'RED',
  memo: '나만 보는 메모',
  isPending: false,
  ...extra,
});

const dbOf = (uid: string) => env.authenticatedContext(uid).firestore();

const infoRef = (db: ReturnType<typeof dbOf>, uid: string, storeId = 's1') =>
  doc(db, `users/${uid}/storeInfos/${storeId}`);

before(async () => {
  env = await createTestEnv('users');
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    for (const uid of ['admin1', 'staff1', 'waiting1', 'outsider']) {
      await setDoc(doc(db, `users/${uid}`), { nickname: `${uid} 닉네임` });
      await setDoc(doc(db, `users/${uid}/private/account`), account);
    }
    await setDoc(doc(db, 'stores/s1'), {
      name: '테스트 점포',
      memberById: { admin1: { role: 'ADMIN' }, staff1: { role: 'STAFF' } },
      waitingMemberById: { waiting1: { role: 'STAFF' } },
    });
    await setDoc(infoRef(db, 'admin1'), storeInfo('ADMIN'));
    await setDoc(infoRef(db, 'staff1'), storeInfo('STAFF', { alias: '내 별명' }));
    await setDoc(infoRef(db, 'waiting1'), storeInfo('STAFF', { isPending: true }));

    // outsider는 다른 점포의 관리자다
    await setDoc(doc(db, 'stores/s2'), {
      name: '다른 점포',
      memberById: { outsider: { role: 'ADMIN' } },
      waitingMemberById: {},
    });
    await setDoc(infoRef(db, 'outsider', 's2'), storeInfo('ADMIN'));
  });
});

// ─── users/{uid}: 서로 읽는 문서 ─────────────────────────────────────────

test('로그인한 사용자는 다른 사용자의 문서를 한 건씩 읽을 수 있다 (이름 표시용)', async () => {
  await assertSucceeds(getDoc(doc(dbOf('outsider'), 'users/staff1')));
});

test('비로그인 사용자는 사용자 문서를 읽지 못한다', async () => {
  const db = env.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(db, 'users/staff1')));
});

test('사용자 목록은 누구도 조회하지 못한다', async () => {
  const db = dbOf('admin1');
  await assertFails(getDocs(collection(db, 'users')));
  await assertFails(
    getDocs(query(collection(db, 'users'), where('nickname', '==', 'staff1 닉네임'))),
  );
});

test('본인은 문서를 만들고 닉네임을 바꿀 수 있다', async () => {
  const db = dbOf('newbie');
  await assertSucceeds(setDoc(doc(db, 'users/newbie'), { nickname: null }));
  await assertSucceeds(updateDoc(doc(db, 'users/newbie'), { nickname: '새닉네임' }));
});

test('본인은 계정 삭제 모양으로 덮어쓸 수 있다 (ADR-0005)', async () => {
  await assertSucceeds(
    setDoc(doc(dbOf('staff1'), 'users/staff1'), {
      nickname: '떠난직원',
      deletedAt: serverTimestamp(),
    }),
  );
});

test('본인도 서로 읽는 문서에 개인정보를 넣지 못한다', async () => {
  const db = dbOf('staff1');
  await assertFails(updateDoc(doc(db, 'users/staff1'), { email: 'hong@example.com' }));
  await assertFails(updateDoc(doc(db, 'users/staff1'), { storeById: {} }));
  await assertFails(setDoc(doc(db, 'users/staff1'), { nickname: '닉네임', name: '홍길동' }));
});

test('닉네임은 문자열이나 null이어야 하고 지울 수 없다', async () => {
  const ref = doc(dbOf('staff1'), 'users/staff1');
  await assertSucceeds(updateDoc(ref, { nickname: null }));
  await assertFails(updateDoc(ref, { nickname: 1 }));
  await assertFails(updateDoc(ref, { nickname: deleteField() }));
});

test('닉네임은 한글·영문·숫자 10자까지만 만들고 바꿀 수 있다', async () => {
  const createWith = async (nickname: string) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await deleteDoc(doc(ctx.firestore(), 'users/newbie'));
    });
    return setDoc(doc(dbOf('newbie'), 'users/newbie'), { nickname });
  };
  const changeTo = (nickname: string) =>
    updateDoc(doc(dbOf('staff1'), 'users/staff1'), { nickname });

  for (const valid of ['힣', '가'.repeat(10), 'azAZ09', '가힣azAZ0189']) {
    await assertSucceeds(createWith(valid));
    await assertSucceeds(changeTo(valid));
  }

  const invalid = [
    '',
    '가'.repeat(11),
    'a'.repeat(11),
    '홍 길동',
    '홍길동 ',
    '홍길동😀',
    '홍\n길동',
    '홍길동\n',
    '홍길동!',
    // 조합이 끝나지 않은 자모. 앱도 저장하지 않는다 (NicknameFormState.isValid)
    'ㄱ',
    'ㅏ',
    'ㆍ',
    '\u1112\u1169\u11bc',
  ];
  for (const nickname of invalid) {
    await assertFails(createWith(nickname));
    await assertFails(changeTo(nickname));
  }
});

test('닉네임을 바꾸지 않는 수정은 기존 닉네임이 형식에 맞지 않아도 막지 않는다', async () => {
  const nickname = '예전 형식의 아주 긴 닉네임 😀';
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'users/staff1'), { nickname });
  });
  const ref = doc(dbOf('staff1'), 'users/staff1');
  await assertSucceeds(updateDoc(ref, { deletedAt: serverTimestamp() }));
  // 계정 삭제는 지금 닉네임을 담아 문서를 통째로 덮어쓴다
  await assertSucceeds(setDoc(ref, { nickname, deletedAt: serverTimestamp() }));
  await assertFails(updateDoc(ref, { nickname: `${nickname}!` }));
});

test('다른 사용자의 문서는 만들거나 고치지 못한다', async () => {
  const db = dbOf('admin1');
  await assertFails(updateDoc(doc(db, 'users/staff1'), { nickname: '탈취' }));
  await assertFails(setDoc(doc(db, 'users/nobody'), { nickname: '사칭' }));
});

test('사용자 문서는 본인도 지우지 못한다', async () => {
  await assertFails(deleteDoc(doc(dbOf('staff1'), 'users/staff1')));
});

// ─── users/{uid}/private/account: 본인 전용 ───────────────────────────────

test('본인은 자신의 계정 정보를 만들고 읽고 고치고 지울 수 있다', async () => {
  const ref = doc(dbOf('newbie'), 'users/newbie/private/account');
  await assertSucceeds(
    setDoc(ref, {
      ...account,
      signUpProvider: 'google.com',
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
      lastLoginAt: serverTimestamp(),
    }),
  );
  await assertSucceeds(getDoc(ref));
  await assertSucceeds(
    updateDoc(ref, { authProviders: ['apple.com'], lastLoginAt: serverTimestamp() }),
  );
  await assertSucceeds(deleteDoc(ref));
});

test('다른 사용자의 계정 정보는 그 점포의 관리자도 읽거나 쓰지 못한다', async () => {
  const db = dbOf('admin1');
  const ref = doc(db, 'users/staff1/private/account');
  await assertFails(getDoc(ref));
  await assertFails(getDocs(collection(db, 'users/staff1/private')));
  await assertFails(updateDoc(ref, { name: '탈취' }));
  await assertFails(deleteDoc(ref));
});

test('계정 정보에 정해지지 않은 필드나 잘못된 값을 넣지 못한다', async () => {
  const ref = doc(dbOf('staff1'), 'users/staff1/private/account');
  await assertFails(updateDoc(ref, { extra: true }));
  await assertFails(updateDoc(ref, { email: 1 }));
  await assertFails(updateDoc(ref, { signUpProvider: ['google.com'] }));
  await assertFails(updateDoc(ref, { name: '가'.repeat(1001) }));
});

// 동의 기록은 안내문 버전과 동의 시각이다. 철회하면 필드를 지운다 (ADR-0010)
for (const field of ['termsConsent', 'screenshotConsent', 'usageDataConsent']) {
  test(`본인은 ${field}를 남기고 철회할 수 있다`, async () => {
    const ref = doc(dbOf('staff1'), 'users/staff1/private/account');
    await assertSucceeds(
      updateDoc(ref, {
        [field]: { version: 1, agreedAt: serverTimestamp() },
        updatedAt: serverTimestamp(),
      }),
    );
    // 동의가 남아 있어도 로그인 기록은 계속 쓸 수 있어야 한다
    await assertSucceeds(updateDoc(ref, { lastLoginAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(ref, { [field]: deleteField() }));
  });

  test(`${field}에 버전과 동의 시각이 아닌 값을 넣지 못한다`, async () => {
    const ref = doc(dbOf('staff1'), 'users/staff1/private/account');
    const agreedAt = serverTimestamp();
    await assertFails(updateDoc(ref, { [field]: true }));
    await assertFails(updateDoc(ref, { [field]: { version: 1 } }));
    await assertFails(updateDoc(ref, { [field]: { agreedAt } }));
    await assertFails(updateDoc(ref, { [field]: { version: '1', agreedAt } }));
    await assertFails(updateDoc(ref, { [field]: { version: 1, agreedAt: '2026-12-27' } }));
    await assertFails(updateDoc(ref, { [field]: { version: 1, agreedAt, extra: true } }));
  });

  test(`다른 사용자의 ${field}는 그 점포의 관리자도 남기지 못한다`, async () => {
    const ref = doc(dbOf('admin1'), 'users/staff1/private/account');
    await assertFails(
      updateDoc(ref, { [field]: { version: 1, agreedAt: serverTimestamp() } }),
    );
  });
}

// 동의를 철회했을 때 지울 Analytics 데이터를 찾는 앱 설치 ID 목록 (ADR-0010)
const androidInstanceId = '0123456789abcdef'.repeat(2);
const iosInstanceId = '0123456789ABCDEF'.repeat(2);

test('본인은 동의한 동안 기기마다 앱 설치 ID를 남기고, 철회하며 동의와 함께 지울 수 있다', async () => {
  const ref = doc(dbOf('staff1'), 'users/staff1/private/account');
  const usageDataConsent = { version: 1, agreedAt: serverTimestamp() };
  await assertSucceeds(updateDoc(ref, { usageDataConsent }));
  await assertSucceeds(updateDoc(ref, { analyticsInstanceIds: arrayUnion(androidInstanceId) }));
  await assertSucceeds(updateDoc(ref, { analyticsInstanceIds: arrayUnion(iosInstanceId) }));
  await assertSucceeds(updateDoc(ref, { lastLoginAt: serverTimestamp() }));
  await assertSucceeds(
    updateDoc(ref, { usageDataConsent: deleteField(), analyticsInstanceIds: deleteField() }),
  );
});

test('동의 없이 앱 설치 ID를 남기거나, 앱 설치 ID를 둔 채 동의만 지우지 못한다', async () => {
  const ref = doc(dbOf('staff1'), 'users/staff1/private/account');
  const usageDataConsent = { version: 1, agreedAt: serverTimestamp() };
  await assertFails(updateDoc(ref, { analyticsInstanceIds: arrayUnion(androidInstanceId) }));

  await assertSucceeds(
    updateDoc(ref, { usageDataConsent, analyticsInstanceIds: [androidInstanceId] }),
  );
  await assertFails(updateDoc(ref, { usageDataConsent: deleteField() }));
});

test('앱 설치 ID 목록에 형식이 다른 값이나 너무 많은 값을 넣지 못한다', async () => {
  const ref = doc(dbOf('staff1'), 'users/staff1/private/account');
  const usageDataConsent = { version: 1, agreedAt: serverTimestamp() };
  await assertSucceeds(updateDoc(ref, { usageDataConsent }));
  const manyIds = (count: number) =>
    Array.from({ length: count }, (_, i) => i.toString(16).padStart(32, '0'));

  await assertSucceeds(updateDoc(ref, { analyticsInstanceIds: manyIds(100) }));
  await assertFails(updateDoc(ref, { analyticsInstanceIds: manyIds(101) }));
  for (const invalid of [
    androidInstanceId,
    [],
    ['짧은 값'],
    [1],
    [androidInstanceId, `${androidInstanceId}0`],
    [androidInstanceId, null],
  ]) {
    await assertFails(updateDoc(ref, { analyticsInstanceIds: invalid }));
  }
});

// ─── users/{uid}/storeInfos/{storeId}: 본인 ──────────────────────────────

test('본인은 자신의 점포 항목을 모두 조회하고 고칠 수 있다', async () => {
  const db = dbOf('staff1');
  await assertSucceeds(getDocs(collection(db, 'users/staff1/storeInfos')));
  await assertSucceeds(
    updateDoc(infoRef(db, 'staff1'), {
      color: 'BLUE',
      memo: '새 메모',
      alias: deleteField(),
      updatedAt: serverTimestamp(),
    }),
  );
});

test('점포 항목에 정해지지 않은 필드나 잘못된 값을 넣지 못한다', async () => {
  const ref = infoRef(dbOf('staff1'), 'staff1');
  await assertFails(updateDoc(ref, { extra: true }));
  await assertFails(updateDoc(ref, { role: 'OWNER' }));
  await assertFails(updateDoc(ref, { name: deleteField() }));
  await assertFails(updateDoc(ref, { memo: '가'.repeat(10001) }));
  await assertFails(updateDoc(ref, { updatedAt: '어제' }));
});

test('본인이 점포 항목의 역할을 관리자로 고쳐도 점포 권한은 생기지 않는다', async () => {
  const db = dbOf('staff1');
  await assertSucceeds(updateDoc(infoRef(db, 'staff1'), { role: 'ADMIN' }));

  await assertFails(updateDoc(doc(db, 'stores/s1'), { name: '탈취' }));
  await assertFails(getDoc(infoRef(db, 'waiting1')));
});

// ─── users/{uid}/storeInfos/{storeId}: 다른 사용자 ────────────────────────

test('관리자가 아니면 다른 사용자의 점포 항목을 읽거나 쓰지 못한다', async () => {
  // 같은 점포의 스태프, 다른 점포의 관리자
  for (const uid of ['staff1', 'outsider']) {
    const db = dbOf(uid);
    await assertFails(getDoc(infoRef(db, 'waiting1')));
    await assertFails(updateDoc(infoRef(db, 'waiting1'), { name: '새 이름' }));
    await assertFails(deleteDoc(infoRef(db, 'waiting1')));
  }
  const anonymous = env.unauthenticatedContext().firestore();
  await assertFails(getDoc(infoRef(anonymous, 'staff1')));
});

test('관리자는 자기 점포 멤버와 승인 대기자의 점포 항목을 읽을 수 있다', async () => {
  const db = dbOf('admin1');
  await assertSucceeds(getDoc(infoRef(db, 'staff1')));
  await assertSucceeds(getDoc(infoRef(db, 'waiting1')));
});

test('관리자도 멤버가 속한 점포 목록은 조회하지 못한다', async () => {
  await assertFails(getDocs(collection(dbOf('admin1'), 'users/staff1/storeInfos')));
});

test('관리자는 멤버가 정하는 색상·메모·별명을 고치지 못한다', async () => {
  const ref = infoRef(dbOf('admin1'), 'staff1');
  await assertFails(updateDoc(ref, { color: 'BLUE' }));
  await assertFails(updateDoc(ref, { memo: '덮어쓰기' }));
  await assertFails(updateDoc(ref, { alias: deleteField() }));
});

test('관리자는 자기 점포와 관계없는 사용자의 점포 항목을 다루지 못한다', async () => {
  const db = dbOf('admin1');
  await assertFails(getDoc(infoRef(db, 'outsider', 's2')));
  await assertFails(updateDoc(infoRef(db, 'outsider', 's2'), { name: '탈취' }));
  await assertFails(deleteDoc(infoRef(db, 'outsider', 's2')));
});

test('관리자는 다른 사용자의 점포 목록에 점포를 넣지 못한다', async () => {
  // 관계없는 사용자는 물론, 멤버라도 문서를 새로 만들 수는 없다
  await env.withSecurityRulesDisabled(async (ctx) => {
    await deleteDoc(infoRef(ctx.firestore(), 'staff1'));
  });
  const db = dbOf('admin1');
  await assertFails(setDoc(infoRef(db, 'outsider', 's1'), storeInfo('STAFF')));
  await assertFails(setDoc(infoRef(db, 'staff1'), storeInfo('STAFF')));
});

test('관리자는 점포 항목이 없는 멤버도 있는지 확인하고 내보낼 수 있다', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await deleteDoc(infoRef(ctx.firestore(), 'staff1'));
  });
  const db = dbOf('admin1');
  await assertSucceeds(getDoc(infoRef(db, 'staff1')));
  await assertSucceeds(deleteDoc(infoRef(db, 'staff1')));
});

test('승인 대기 명단 필드가 없는 점포에서도 관리자는 멤버의 점포 항목을 고칠 수 있다', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await updateDoc(doc(ctx.firestore(), 'stores/s1'), { waitingMemberById: deleteField() });
  });
  await assertSucceeds(updateDoc(infoRef(dbOf('admin1'), 'staff1'), { name: '새 이름' }));
});

// ─── 앱이 점포 문서와 한 트랜잭션으로 쓰는 경로 (StoreFirestoreDataSource) ───

test('점포 생성: 점포와 표식, 본인의 점포 항목을 함께 만든다', async () => {
  const db = dbOf('newbie');
  await assertSucceeds(
    runTransaction(db, async (tx) => {
      tx.set(doc(db, 'stores/new'), {
        name: '새 점포',
        memberById: { newbie: { role: 'ADMIN' } },
        waitingMemberById: {},
        inviteInfo: null,
      });
      tx.set(doc(db, 'storeIds/new'), {});
      tx.set(infoRef(db, 'newbie', 'new'), {
        ...storeInfo('ADMIN'),
        updatedAt: serverTimestamp(),
      });
    }),
  );
});

test('가입 신청과 신청 취소: 신청자가 본인의 점포 항목을 만들고 지운다', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await updateDoc(doc(ctx.firestore(), 'stores/s1'), {
      inviteInfo: { inviteCode: 'AB3D9F', createdAt: new Date() },
    });
  });
  const db = dbOf('newbie');
  await assertSucceeds(
    runTransaction(db, async (tx) => {
      tx.update(doc(db, 'stores/s1'), {
        'waitingMemberById.newbie': { role: 'STAFF' },
        updatedAt: serverTimestamp(),
      });
      tx.set(infoRef(db, 'newbie'), storeInfo('STAFF', { isPending: true }));
    }),
  );
  await assertSucceeds(
    runTransaction(db, async (tx) => {
      tx.update(doc(db, 'stores/s1'), {
        'memberById.newbie': deleteField(),
        'waitingMemberById.newbie': deleteField(),
        updatedAt: serverTimestamp(),
      });
      tx.delete(infoRef(db, 'newbie'));
    }),
  );
});

test('가입 승인: 관리자가 역할을 쓰고 승인 대기 표시를 지운다', async () => {
  const db = dbOf('admin1');
  await assertSucceeds(
    runTransaction(db, async (tx) => {
      tx.update(doc(db, 'stores/s1'), {
        'waitingMemberById.waiting1': deleteField(),
        'memberById.waiting1': { role: 'VIEWER' },
        updatedAt: serverTimestamp(),
      });
      tx.update(infoRef(db, 'waiting1'), {
        role: 'VIEWER',
        isPending: deleteField(),
        updatedAt: serverTimestamp(),
      });
    }),
  );
});

test('역할 변경: 관리자가 점포 문서와 점포 항목의 역할을 함께 바꾼다', async () => {
  const db = dbOf('admin1');
  await assertSucceeds(
    runTransaction(db, async (tx) => {
      tx.update(doc(db, 'stores/s1'), { 'memberById.staff1.role': 'VIEWER' });
      tx.update(infoRef(db, 'staff1'), { role: 'VIEWER', updatedAt: serverTimestamp() });
    }),
  );
});

test('관리자는 점포 항목의 역할을 점포 문서와 다르게 바꾸지 못한다', async () => {
  // 앱은 점포 항목의 역할로 점포 나가기와 계정 삭제를 막으므로, 관리자로 바꿀 수 있으면
  // 멤버를 점포에 묶어 둘 수 있다
  const db = dbOf('admin1');
  await assertFails(updateDoc(infoRef(db, 'staff1'), { role: 'ADMIN' }));
  await assertFails(updateDoc(infoRef(db, 'waiting1'), { role: 'ADMIN' }));
  await assertFails(
    runTransaction(db, async (tx) => {
      tx.update(doc(db, 'stores/s1'), { 'memberById.staff1.role': 'VIEWER' });
      tx.update(infoRef(db, 'staff1'), { role: 'ADMIN' });
    }),
  );
});

test('추방과 거절: 관리자가 상대의 점포 항목을 지운다', async () => {
  const db = dbOf('admin1');
  for (const uid of ['staff1', 'waiting1']) {
    await assertSucceeds(
      runTransaction(db, async (tx) => {
        tx.update(doc(db, 'stores/s1'), {
          [`memberById.${uid}`]: deleteField(),
          [`waitingMemberById.${uid}`]: deleteField(),
          updatedAt: serverTimestamp(),
        });
        tx.delete(infoRef(db, uid));
      }),
    );
  }
});

test('점포 나가기: 멤버가 본인의 점포 항목을 지운다', async () => {
  const db = dbOf('staff1');
  await assertSucceeds(
    runTransaction(db, async (tx) => {
      tx.update(doc(db, 'stores/s1'), {
        'memberById.staff1': deleteField(),
        'waitingMemberById.staff1': deleteField(),
        updatedAt: serverTimestamp(),
      });
      tx.delete(infoRef(db, 'staff1'));
    }),
  );
});

test('관리자 위임: 물러나는 관리자가 두 사람의 역할을 함께 바꾼다', async () => {
  const db = dbOf('admin1');
  await assertSucceeds(
    runTransaction(db, async (tx) => {
      await tx.get(doc(db, 'stores/s1'));
      await tx.get(infoRef(db, 'admin1'));
      await tx.get(infoRef(db, 'staff1'));
      tx.update(doc(db, 'stores/s1'), {
        'memberById.admin1.role': 'STAFF',
        'memberById.staff1.role': 'ADMIN',
        updatedAt: serverTimestamp(),
      });
      tx.update(infoRef(db, 'admin1'), { role: 'STAFF', updatedAt: serverTimestamp() });
      tx.update(infoRef(db, 'staff1'), { role: 'ADMIN', updatedAt: serverTimestamp() });
    }),
  );

  // 물러난 뒤에는 더 이상 다른 멤버의 점포 항목을 다루지 못한다
  await assertFails(updateDoc(infoRef(db, 'staff1'), { name: '새 이름' }));
});

test('멤버가 많은 점포도 이름 변경·삭제·복구·영구 삭제가 규칙의 문서 조회 한도에 걸리지 않는다', async () => {
  const uids = ['admin1', ...MANY_STAFF];
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'stores/big'), {
      name: '큰 점포',
      memberById: Object.fromEntries(
        uids.map((uid) => [uid, { role: uid === 'admin1' ? 'ADMIN' : 'STAFF' }]),
      ),
      waitingMemberById: {},
    });
    for (const uid of uids) {
      await setDoc(infoRef(db, uid, 'big'), storeInfo(uid === 'admin1' ? 'ADMIN' : 'STAFF'));
    }
  });

  const db = dbOf('admin1');
  const storeRef = doc(db, 'stores/big');
  /** 앱처럼 점포와 멤버의 점포 항목을 모두 읽은 뒤 [store]와 [info]를 한 번에 쓴다 */
  const writeAll = (store: Record<string, unknown>, info: Record<string, unknown>) =>
    runTransaction(db, async (tx) => {
      await tx.get(storeRef);
      for (const uid of uids) await tx.get(infoRef(db, uid, 'big'));
      tx.update(storeRef, { ...store, updatedAt: serverTimestamp() });
      for (const uid of uids) {
        tx.update(infoRef(db, uid, 'big'), { ...info, updatedAt: serverTimestamp() });
      }
    });

  await assertSucceeds(writeAll({ name: '바뀐 이름' }, { name: '바뀐 이름' }));
  await assertSucceeds(
    writeAll(
      {
        deletedAt: serverTimestamp(),
        expiresAt: Timestamp.fromMillis(Date.now() + 8 * DAY_MILLIS),
        inviteInfo: null,
      },
      { deletedAt: serverTimestamp() },
    ),
  );
  await assertSucceeds(
    writeAll(
      { deletedAt: deleteField(), expiresAt: deleteField() },
      { deletedAt: deleteField() },
    ),
  );
  await assertSucceeds(
    runTransaction(db, async (tx) => {
      await tx.get(storeRef);
      for (const uid of uids) await tx.get(infoRef(db, uid, 'big'));
      tx.delete(storeRef);
      for (const uid of uids) tx.delete(infoRef(db, uid, 'big'));
    }),
  );
});
