import { type Auth, type UserRecord } from 'firebase-admin/auth';
import {
  type DocumentReference,
  type DocumentSnapshot,
  type Firestore,
} from 'firebase-admin/firestore';

import { purgeEach, type PurgeResult, purgeUser } from './purge_user.js';

/** 로그인만 하고 가입을 마치지 않은 계정을 지우기까지의 기간. 처리방침에 적은 기간과 같아야 한다 */
const UNFINISHED_SIGN_UP_DAYS = 30;

/**
 * 만든 지 [UNFINISHED_SIGN_UP_DAYS]일이 지나도록 닉네임을 정하지 않은 계정을 지운다 (ADR-0011).
 * 계정을 삭제한 뒤에 남은 것도 함께 지운다 (ADR-0005).
 *
 * 사용자 문서를 만들지 못한 계정도 찾도록 문서가 아니라 로그인 정보(Auth)에서 시작한다.
 * 계정을 삭제했는데 로그인 정보만 남은 계정도 여기서 지운다. 앱이 마지막 단계에서 실패하면 생긴다.
 *
 * ponytail: 매주 30일이 지난 모든 계정의 문서를 읽는다. 사용자가 수만 명이 되면 읽기 비용을 다시 본다.
 */
export async function purgeUnfinishedSignUps(
  db: Firestore,
  auth: Auth,
  now: Date,
): Promise<PurgeResult> {
  const cutoff = now.getTime() - UNFINISHED_SIGN_UP_DAYS * 24 * 60 * 60 * 1000;
  const results = [await purgeDocsWithoutAuth(db, auth)];
  let pageToken: string | undefined;
  do {
    const page = await auth.listUsers(1000, pageToken);
    const old = page.users.filter(
      ({ metadata }) => new Date(metadata.creationTime).getTime() < cutoff,
    );
    results.push(await purgeUnfinishedOf(db, auth, old));
    pageToken = page.pageToken;
  } while (pageToken);
  return {
    count: results.reduce((sum, { count }) => sum + count, 0),
    errors: results.flatMap(({ errors }) => errors),
  };
}

async function purgeUnfinishedOf(
  db: Firestore,
  auth: Auth,
  users: UserRecord[],
): Promise<PurgeResult> {
  if (users.length === 0) return { count: 0, errors: [] };

  const docs = await db.getAll(...users.map(({ uid }) => db.doc(`users/${uid}`)));
  const targets = docs.filter((doc) => !isMember(doc));
  return purgeEach(targets, ({ ref }) => purgeUnlessMember(db, auth, ref));
}

/** 가입을 마쳤고 삭제하지 않은 계정인지 */
function isMember(user: DocumentSnapshot): boolean {
  return user.get('deletedAt') == null && user.get('nickname') != null;
}

/**
 * 계정을 지운다. 대상을 고른 뒤에 돌아와 가입을 마쳤을 수 있으므로 다시 확인하고, 그랬으면
 * 그대로 두고 false를 돌려준다.
 *
 * 로그인 정보를 마지막에 지워야 중간에 실패해도 다음 주에 로그인 정보에서 다시 찾는다.
 */
async function purgeUnlessMember(
  db: Firestore,
  auth: Auth,
  ref: DocumentReference,
): Promise<boolean> {
  const state = await db.runTransaction(async (tx) => {
    const user = await tx.get(ref);
    if (isMember(user)) return 'member';
    // 삭제된 계정의 닉네임은 작성한 예약이 남은 동안 필요하므로 문서는 두고 로그인 정보만 지운다
    if (user.get('deletedAt') != null) return 'deleted';
    // 확인과 한 번에 지워야 그 사이에 정한 닉네임을 지우지 않는다. 그 뒤로는 문서가 없어 정할 수 없다
    tx.delete(ref);
    return 'unfinished';
  });
  if (state === 'member') return false;

  if (state === 'unfinished') await purgeUser(db, ref);
  await auth.deleteUser(ref.id);
  return true;
}

/** 한 번에 조회할 수 있는 로그인 정보의 최대 개수 */
const MAX_GET_USERS = 100;

/**
 * 로그인 정보 없이 문서만 있는, 닉네임을 정하지 않은 사용자를 지운다.
 *
 * 계정을 삭제해도 다른 기기에 이미 발급된 토큰은 최대 1시간 유효하다. 그 사이 앱을 켜면 이메일과
 * 이름이 담긴 문서를 새 사용자로 다시 만드는데, 로그인 정보가 없어 계정 목록으로는 찾지 못한다.
 */
async function purgeDocsWithoutAuth(db: Firestore, auth: Auth): Promise<PurgeResult> {
  const unnamed = await db.collection('users').where('nickname', '==', null).get();
  const uids = unnamed.docs.filter((doc) => doc.get('deletedAt') == null).map(({ id }) => id);

  const ghosts: string[] = [];
  for (let start = 0; start < uids.length; start += MAX_GET_USERS) {
    const chunk = uids.slice(start, start + MAX_GET_USERS);
    const { users } = await auth.getUsers(chunk.map((uid) => ({ uid })));
    const alive = new Set(users.map(({ uid }) => uid));
    ghosts.push(...chunk.filter((uid) => !alive.has(uid)));
  }
  return purgeEach(ghosts, (uid) => purgeUser(db, db.doc(`users/${uid}`)));
}
