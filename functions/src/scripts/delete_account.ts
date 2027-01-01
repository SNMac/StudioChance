/**
 * 메일로 받은 계정 삭제 요청을 처리한다. 앱을 쓸 수 없는 사람의 계정을 운영자가 대신 지운다.
 *
 * 처음 한 번 `gcloud auth application-default login`으로 로그인하고 `functions/`에서 실행한다.
 *
 *   npm run delete-account -- --project studio-chance --email 가입한@이메일
 *
 * 무엇을 할지만 보여주고 아무것도 바꾸지 않는다. 확인한 뒤 `--execute`를 붙여 다시 실행한다.
 * 다른 멤버가 있는 관리자 점포는 메일에 적힌 대로 점포마다 하나를 붙인다 (여러 번 쓸 수 있다).
 *
 *   --delegate <점포 ID>=<새 관리자 uid>   위임하고 나간다
 *   --delete-store <점포 ID>               예약까지 바로 영구 삭제한다. 복구할 수 없다
 */
import { parseArgs } from 'node:util';

import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';

import { ROLE_DISPLAY_NAMES } from '../notifications/member_role.js';
import {
  type AccountDeletionPlan,
  deleteAccount,
  type OtherMember,
  planAccountDeletion,
  type StoreDecision,
  type StoreDecisions,
  type StorePlan,
} from '../users/delete_account.js';

async function main(): Promise<void> {
  const { values } = parseArgs({
    options: {
      project: { type: 'string' },
      email: { type: 'string' },
      delegate: { type: 'string', multiple: true, default: [] },
      'delete-store': { type: 'string', multiple: true, default: [] },
      execute: { type: 'boolean', default: false },
    },
  });
  const { project, email } = values;
  // 프로젝트를 생략하면 로그인 정보에 저장된 프로젝트를 쓰게 되어 prod를 지울 수 있다
  if (!project || !email) throw new Error('--project와 --email을 모두 적어야 합니다');

  // 개인 로그인으로 Auth API를 부를 때 필요하다. 정하지 않으면 요청이 거부된다
  process.env.GOOGLE_CLOUD_QUOTA_PROJECT = project;
  const app = initializeApp({ projectId: project });
  const db = getFirestore(app);
  const auth = getAuth(app);

  const decisions = parseDecisions(values.delegate, values['delete-store']);
  const plan = await planAccountDeletion(db, auth, email, decisions);
  console.log(describePlan(project, plan));

  if (!values.execute) {
    console.log('\n아직 아무것도 바꾸지 않았습니다. 이대로 지우려면 --execute를 붙여 다시 실행하세요.');
    return;
  }
  await deleteAccount(db, auth, plan);
  console.log('\n계정을 삭제했습니다.');
}

function parseDecisions(delegations: string[], deletions: string[]): StoreDecisions {
  const decisions: [string, StoreDecision][] = [
    ...delegations.map((value): [string, StoreDecision] => {
      const [storeId, delegateTo, ...rest] = value.split('=');
      if (!storeId || !delegateTo || rest.length > 0) {
        throw new Error(`--delegate는 <점포 ID>=<새 관리자 uid>로 적어야 합니다: ${value}`);
      }
      return [storeId, { delegateTo }];
    }),
    ...deletions.map((storeId): [string, StoreDecision] => [storeId, 'permanentlyDelete']),
  ];
  const byStoreId = Object.fromEntries(decisions);
  if (Object.keys(byStoreId).length < decisions.length) {
    throw new Error('한 점포에 --delegate와 --delete-store를 두 번 이상 적었습니다');
  }
  return byStoreId;
}

function describePlan(project: string, { uid, nickname, stores }: AccountDeletionPlan): string {
  return [
    `프로젝트: ${project}`,
    `계정: ${nickname ?? '(닉네임 없음)'} · ${uid}`,
    ...(stores.length === 0 ? ['점포: 없음'] : stores.map(describeStore)),
  ].join('\n');
}

function describeStore(store: StorePlan): string {
  const label = `${store.name} (${store.storeId})`;
  switch (store.action) {
    case 'cancelJoinRequest':
      return `가입 신청 취소: ${label}`;
    case 'leave':
      return `점포 나가기: ${label}`;
    case 'permanentlyDelete':
      return `점포 영구 삭제 (예약 포함): ${label}`;
    case 'delegate':
      return `관리자 위임 후 나가기: ${label} → ${describeMember(store.to)}`;
    case 'undecided':
      return [
        `위임하거나(--delegate) 영구 삭제해야 함(--delete-store): ${label}`,
        ...store.otherMembers.map((member) => `  - ${describeMember(member)}`),
      ].join('\n');
  }
}

function describeMember({ uid, nickname, role }: OtherMember): string {
  return `${nickname ?? '(닉네임 없음)'} · ${role ? ROLE_DISPLAY_NAMES[role] : '역할 없음'} · ${uid}`;
}

main().catch((error: unknown) => {
  if ((error as { code?: string }).code === 'auth/user-not-found') {
    console.error(
      '이 이메일로 가입한 계정이 없습니다. Apple로 로그인하면서 이메일을 가렸다면 Apple이 만든 전달용 주소로\n' +
        '가입되어 있습니다. 요청한 사람에게 마이페이지나 기기의 Apple 계정 설정에 보이는 주소를 물어보세요.',
    );
  } else {
    console.error(error instanceof Error ? error.message : error);
  }
  process.exitCode = 1;
});
