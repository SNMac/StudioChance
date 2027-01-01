import { after, beforeEach } from 'node:test';

import { deleteApp, initializeApp } from 'firebase-admin/app';
import { type Firestore, getFirestore } from 'firebase-admin/firestore';

import { projectIdFor } from '../rules/helpers.js';

/**
 * 에뮬레이터에 붙은 Firestore. 테스트마다 먼저 [collections]를 비우고, 끝나면 앱을 정리한다.
 *
 * 이름 없는 기본 앱으로 만든다. syncHolidays처럼 db를 받지 않고 기본 앱을 쓰는 함수가 있고,
 * 파일마다 프로세스가 달라 겹치지 않는다. [suffix]는 파일마다 달라야 한다 (projectIdFor 참고).
 */
export function setUpFirestore(suffix: string, collections: string[]): Firestore {
  const app = initializeApp({ projectId: projectIdFor(suffix) });
  const db = getFirestore(app);

  after(() => deleteApp(app));
  beforeEach(async () => {
    for (const collection of collections) {
      await db.recursiveDelete(db.collection(collection));
    }
  });

  return db;
}
