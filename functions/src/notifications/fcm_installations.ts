import type { Firestore } from 'firebase-admin/firestore';

/**
 * 푸시 알림을 받을 기기의 등록 정보: `fcmInstallations/{fid} = { uid, updatedAt }` (ADR-0008).
 * 문서 ID가 FID(Firebase Installation ID)이고, 기기 하나의 소유자는 `uid` 한 명이다.
 * 등록은 앱이 한다. 이름은 앱의 `UserFirestoreDataSource`·firestore.rules와 같아야 한다
 * (계약 테스트 `contract/shared_constants.test.ts`가 검사한다).
 */
export const FCM_INSTALLATIONS_COLLECTION = 'fcmInstallations';

/** Firestore의 `in` 조건 하나에 넣을 수 있는 값의 최대 개수 */
const MAX_IN_VALUES = 30;

/** [uids]가 소유한 모든 기기의 FID */
export async function findFidsOf(db: Firestore, uids: string[]): Promise<string[]> {
  const chunks: string[][] = [];
  for (let start = 0; start < uids.length; start += MAX_IN_VALUES) {
    chunks.push(uids.slice(start, start + MAX_IN_VALUES));
  }

  const results = await Promise.all(
    chunks.map((chunk) => db.collection(FCM_INSTALLATIONS_COLLECTION).where('uid', 'in', chunk).select().get()),
  );
  return results.flatMap((result) => result.docs.map((doc) => doc.id));
}

/** [fids]의 등록 문서를 지운다. 이미 없는 문서는 그냥 넘어간다 */
export async function deleteFcmInstallations(db: Firestore, fids: string[]): Promise<void> {
  await Promise.all(fids.map((fid) => db.collection(FCM_INSTALLATIONS_COLLECTION).doc(fid).delete()));
}
