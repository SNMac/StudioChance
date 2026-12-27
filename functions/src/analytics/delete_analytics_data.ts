import { logger } from 'firebase-functions/v2';
import { onDocumentWritten } from 'firebase-functions/v2/firestore';
import { defineString } from 'firebase-functions/params';
import { GoogleAuth } from 'google-auth-library';

/**
 * 사용 데이터를 모으는 기기들의 앱 설치 ID(Analytics app instance ID)를 담는 계정 문서 필드.
 * 앱의 `UserFirestoreDataSource`·firestore.rules와 같아야 한다
 * (계약 테스트 `contract/shared_constants.test.ts`가 검사한다).
 */
export const ANALYTICS_INSTANCE_IDS_FIELD = 'analyticsInstanceIds';

/** 프로젝트에 연결된 Google Analytics 속성 번호. `functions/.env.<프로젝트 ID>`에 있다 */
const GA_PROPERTY_ID = defineString('GA_PROPERTY_ID');

const googleAuth = new GoogleAuth({
  scopes: 'https://www.googleapis.com/auth/analytics.edit',
});

type AccountData = Record<string, unknown> | undefined;

/** 테스트에서 네트워크를 바꿔 끼우기 위한 의존성. 실패하면 예외를 던진다 */
type SendDeletion = (url: string, body: { appInstanceId: string }) => Promise<unknown>;

function instanceIdsOf(account: AccountData): string[] {
  return (account?.[ANALYTICS_INSTANCE_IDS_FIELD] as string[] | undefined) ?? [];
}

/**
 * 계정 문서에서 사라진 앱 설치 ID마다 Google Analytics에 데이터 삭제를 요청하고 그 수를 돌려준다.
 *
 * 일부가 실패해도 나머지는 끝까지 요청하고, 마지막에 예외를 던져 재시도하게 한다. 재시도하면
 * 이미 요청한 ID도 다시 보내지만, 그때까지의 데이터를 지우라는 같은 요청이라 문제가 없다.
 */
export async function deleteRemovedInstances({
  before,
  after,
  propertyId,
  send,
}: {
  before: AccountData;
  after: AccountData;
  propertyId: string;
  send: SendDeletion;
}): Promise<number> {
  const remaining = new Set(instanceIdsOf(after));
  const removed = instanceIdsOf(before).filter((id) => !remaining.has(id));

  const url = `https://analyticsadmin.googleapis.com/v1alpha/properties/${propertyId}:submitUserDeletion`;
  const results = await Promise.allSettled(
    removed.map((appInstanceId) => send(url, { appInstanceId })),
  );

  const errors: unknown[] = [];
  results.forEach((result, index) => {
    if (result.status === 'fulfilled') return;
    errors.push(result.reason);
    // 재시도까지 모두 실패하면 이 ID는 여기에만 남는다. 원인을 고친 뒤 직접 요청할 때 쓴다
    logger.error('Analytics 데이터 삭제 요청 실패', {
      appInstanceId: removed[index],
      error: String(result.reason),
    });
  });
  if (errors.length > 0) {
    throw new AggregateError(errors, 'Analytics 데이터 삭제 요청 일부 실패');
  }
  return removed.length;
}

/**
 * 사용 데이터 수집 동의를 철회하거나 계정을 삭제하면, 그 계정으로 모은 Analytics 데이터를
 * 모든 기기에서 지우도록 요청한다 (ADR-0010).
 *
 * 앱이 직접 요청하지 않고 계정 문서에서 사라진 ID를 보고 정한다. 철회한 기기는 다른 기기나
 * 재설치하기 전의 ID를 모르고, 요청이 실패해도 앱을 켤 때까지 기다리지 않고 재시도할 수 있다.
 * 로그인할 때마다 계정 문서를 쓰므로 대부분은 할 일 없이 끝난다.
 */
export const deleteAnalyticsData = onDocumentWritten(
  {
    document: 'users/{uid}/private/account',
    region: 'asia-northeast3',
    retry: true,
  },
  async (event) => {
    const count = await deleteRemovedInstances({
      before: event.data?.before.data(),
      after: event.data?.after.data(),
      propertyId: GA_PROPERTY_ID.value(),
      send: (url, data) => googleAuth.request({ url, method: 'POST', data }),
    });
    if (count > 0) {
      logger.info('Analytics 데이터 삭제 요청 완료', { uid: event.params.uid, count });
    }
  },
);
