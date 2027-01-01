import { type Auth } from 'firebase-admin/auth';
import {
  type DocumentSnapshot,
  FieldPath,
  FieldValue,
  type Firestore,
  GrpcStatus,
  type QueryDocumentSnapshot,
  type Timestamp,
} from 'firebase-admin/firestore';

import { deleteFcmInstallations, findFidsOf } from '../notifications/fcm_installations.js';
import { isAdmin, type MemberInfo, type Role, ROLES } from '../notifications/member_role.js';
import { USER_STORE_INFOS_COLLECTION } from '../stores/cascade_store_delete.js';

/** 다른 멤버가 있는 관리자 점포를 그 멤버(uid)에게 위임할지, 복구 기간 없이 영구 삭제할지 */
export type StoreDecision = { delegateTo: string } | 'permanentlyDelete';

/** 점포 ID마다 정한 것 */
export type StoreDecisions = Record<string, StoreDecision>;

/** 점포에 남는 다른 멤버 */
export type OtherMember = { uid: string; nickname: string | null; role: Role | undefined };

type PlannedStore = {
  storeId: string;
  name: string;
  /** 계획을 세울 때 읽은 점포의 수정 시각. 지우는 동안 점포가 바뀌었는지 본다 */
  updateTime: Timestamp;
};

type UndecidedStore = PlannedStore & { action: 'undecided'; otherMembers: OtherMember[] };

export type StorePlan =
  | UndecidedStore
  | (PlannedStore & { action: 'delegate'; to: OtherMember })
  | (PlannedStore & { action: 'cancelJoinRequest' | 'leave' | 'permanentlyDelete' });

export type AccountDeletionPlan = {
  uid: string;
  nickname: string | null;
  stores: StorePlan[];
};

/**
 * 메일로 받은 계정 삭제 요청에서 점포마다 할 일을 정한다. 아무것도 바꾸지 않는다.
 *
 * 규칙은 앱의 계정 삭제(`AuthUseCase.delete`, ADR-0005)와 같다. 다른 멤버가 있는 관리자 점포는
 * 메일에 적힌 대로 [decisions]에 넘겨야 하고, 넘기지 않으면 `undecided`로 남는다.
 */
export async function planAccountDeletion(
  db: Firestore,
  auth: Auth,
  email: string,
  decisions: StoreDecisions,
): Promise<AccountDeletionPlan> {
  const { uid } = await auth.getUserByEmail(email);
  const user = await db.doc(`users/${uid}`).get();
  const [joined, applied] = await Promise.all(
    ['memberById', 'waitingMemberById'].map((field) =>
      db.collection('stores').where(new FieldPath(field, uid, 'role'), 'in', ROLES).get(),
    ),
  );
  const stores = await Promise.all(
    [...joined.docs, ...applied.docs].map((store) => planStore(db, uid, store)),
  );

  for (const storeId of Object.keys(decisions)) {
    if (!stores.some((store) => store.storeId === storeId && store.action === 'undecided')) {
      throw new Error(`다른 멤버가 있는 관리자 점포가 아니라 위임하거나 영구 삭제할 수 없습니다: ${storeId}`);
    }
  }
  const decided = stores.map((store) =>
    store.action === 'undecided' ? decide(store, decisions[store.storeId]) : store,
  );
  // 되돌릴 수 없는 영구 삭제는 앱처럼 마지막에 한다
  const isPermanent = ({ action }: StorePlan) => action === 'permanentlyDelete';
  return {
    uid,
    nickname: nicknameOf(user),
    stores: [...decided.filter((store) => !isPermanent(store)), ...decided.filter(isPermanent)],
  };
}

async function planStore(
  db: Firestore,
  uid: string,
  store: QueryDocumentSnapshot,
): Promise<StorePlan> {
  const members = (store.get('memberById') ?? {}) as Record<string, MemberInfo>;
  const base = {
    storeId: store.id,
    name: store.get('name') as string,
    updateTime: store.updateTime,
  };

  if (!(uid in members)) return { ...base, action: 'cancelJoinRequest' };
  if (!isAdmin(members[uid])) return { ...base, action: 'leave' };

  const otherUids = Object.keys(members).filter((memberUid) => memberUid !== uid);
  if (otherUids.length === 0 || store.get('deletedAt') != null) {
    return { ...base, action: 'permanentlyDelete' };
  }
  const users = await db.getAll(...otherUids.map((otherUid) => db.doc(`users/${otherUid}`)));
  return {
    ...base,
    action: 'undecided',
    otherMembers: users.map((user) => ({
      uid: user.id,
      nickname: nicknameOf(user),
      role: members[user.id].role,
    })),
  };
}

function decide(
  store: UndecidedStore,
  decision: StoreDecision | undefined,
): StorePlan {
  if (decision === undefined) return store;

  const { storeId, name, updateTime, otherMembers } = store;
  const base = { storeId, name, updateTime };
  if (decision === 'permanentlyDelete') return { ...base, action: decision };

  const to = otherMembers.find(({ uid }) => uid === decision.delegateTo);
  if (!to) throw new Error(`${name}의 다른 멤버가 아니라 위임할 수 없습니다: ${decision.delegateTo}`);
  return { ...base, action: 'delegate', to };
}

function nicknameOf(user: DocumentSnapshot): string | null {
  return (user.get('nickname') as string | null | undefined) ?? null;
}

/**
 * [planAccountDeletion]이 정한 대로 계정을 지운다. 정하지 않은 점포가 있으면 아무것도 바꾸지 않고
 * 실패한다. 계획을 세운 뒤에 바뀐 점포를 만나면 그 점포를 그대로 두고 멈춘다.
 *
 * 앱의 계정 삭제와 다른 점: Apple 로그인 연결은 끊지 못하고(사용자의 인증이 필요하다), 나간 점포의
 * 관리자에게 알림이 가지 않는다.
 */
export async function deleteAccount(
  db: Firestore,
  auth: Auth,
  { uid, nickname, stores }: AccountDeletionPlan,
): Promise<void> {
  const undecided = stores.filter(({ action }) => action === 'undecided');
  if (undecided.length > 0) {
    throw new Error(
      `다른 멤버가 있는 관리자 점포를 위임할지 영구 삭제할지 정해야 합니다: ${undecided.map(({ name }) => name).join(', ')}`,
    );
  }

  // 나가기를 Admin SDK로 쓰면 알림 함수가 추방으로 보고 본인에게 알린다. 기기 등록이 없으면 보내지 않는다
  await deleteFcmInstallations(db, await findFidsOf(db, [uid]));

  for (const store of stores) {
    try {
      await cleanUpStore(db, uid, store);
    } catch (error) {
      if (!isStoreChanged(error)) throw error;
      throw new Error(
        `계획을 세운 뒤에 점포가 바뀌어 멈췄습니다. --execute 없이 다시 실행해 계획부터 확인하세요: ${store.name}`,
        { cause: error },
      );
    }
  }

  // 앱의 markAccountDeleted(user_data_source.dart)와 같은 모양으로 남긴다
  const userRef = db.doc(`users/${uid}`);
  const batch = db.batch();
  batch.set(userRef, { nickname, deletedAt: FieldValue.serverTimestamp() });
  batch.delete(userRef.collection('private').doc('account'));
  for (const ref of await userRef.collection(USER_STORE_INFOS_COLLECTION).listDocuments()) {
    batch.delete(ref);
  }
  await batch.commit();

  // 마지막에 지워야 중간에 실패해도 같은 이메일로 다시 실행할 수 있다
  await auth.deleteUser(uid);
}

/** [cleanUpStore]가 건 수정 시각 조건에 맞지 않아 실패했는지. 그 사이 점포가 지워진 경우도 포함한다 */
function isStoreChanged(error: unknown): boolean {
  const { code } = error as { code?: unknown };
  return code === GrpcStatus.FAILED_PRECONDITION || code === GrpcStatus.NOT_FOUND;
}

async function cleanUpStore(db: Firestore, uid: string, store: StorePlan): Promise<void> {
  const storeRef = db.doc(`stores/${store.storeId}`);
  // 그 사이 새 멤버가 들어온 점포를 지우거나, 나간 사람에게 위임하지 않는다
  const unchanged = { lastUpdateTime: store.updateTime };
  const storeInfoRef = (memberUid: string) =>
    db.doc(`users/${memberUid}/${USER_STORE_INFOS_COLLECTION}/${store.storeId}`);

  if (store.action === 'permanentlyDelete') {
    // 예약과 멤버의 점포 항목은 cascadeStoreDelete가 지우고 남은 멤버에게 알린다
    await storeRef.delete(unchanged);
    return;
  }

  const batch = db.batch();
  batch.update(
    storeRef,
    'updatedAt',
    FieldValue.serverTimestamp(),
    new FieldPath('memberById', uid),
    FieldValue.delete(),
    new FieldPath('waitingMemberById', uid),
    FieldValue.delete(),
    // 관리자가 없는 순간이 생기지 않도록 나가기와 한 번에 쓴다
    ...(store.action === 'delegate'
      ? [new FieldPath('memberById', store.to.uid, 'role'), 'ADMIN']
      : []),
    unchanged,
  );
  batch.delete(storeInfoRef(uid));
  // 점포 항목의 역할은 화면에 쓰는 사본이라 없으면 만들지 않는다
  if (store.action === 'delegate' && (await storeInfoRef(store.to.uid).get()).exists) {
    batch.update(storeInfoRef(store.to.uid), {
      role: 'ADMIN',
      updatedAt: FieldValue.serverTimestamp(),
    });
  }
  await batch.commit();
}
