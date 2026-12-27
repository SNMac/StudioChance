import { logger } from 'firebase-functions/v2';
import {
  onNewAnrIssuePublished,
  onNewFatalIssuePublished,
  onNewNonfatalIssuePublished,
  onRegressionAlertPublished,
  onVelocityAlertPublished,
  type CrashlyticsEvent,
  type Issue,
} from 'firebase-functions/v2/alerts/crashlytics';
import { defineSecret, projectID } from 'firebase-functions/params';

/**
 * 알림을 받을 Discord 채널의 웹훅 주소. 아는 사람은 누구나 채널에 글을 쓸 수 있어 Secret으로 둔다.
 * dev·prod 각각 `firebase functions:secrets:set`으로 넣는다.
 */
const DISCORD_WEBHOOK_URL = defineSecret('DISCORD_WEBHOOK_URL');

/** Discord 메시지 한도(2000자)를 넘지 않도록 자르는 이슈 제목의 길이 */
const MAX_TITLE_LENGTH = 1000;

const PLATFORM_NAMES: Record<string, string> = { android: 'Android', ios: 'iOS' };

/** 테스트에서 네트워크를 바꿔 끼우기 위한 의존성 */
type Send = (url: URL, init: RequestInit) => Promise<Response>;

/**
 * Crashlytics 이슈를 Discord 채널에 알린다. 보내지 못하면 예외를 던진다.
 *
 * 이슈의 부제목(`subtitle`)은 보내지 않는다. 예외 메시지가 그대로 들어 있어 사용자 정보가
 * 섞일 수 있다. 자세한 내용은 링크로 연 콘솔에서 본다.
 */
export async function postIssue({
  label,
  issue,
  appId,
  projectId,
  webhookUrl,
  send = fetch,
}: {
  label: string;
  issue: Issue;
  appId: string;
  projectId: string;
  webhookUrl: string;
  send?: Send;
}): Promise<void> {
  // 앱 ID 형식: 1:<프로젝트 번호>:<플랫폼>:<해시>
  const platform = appId.split(':')[2];
  const title = issue.title.replaceAll('`', "'").slice(0, MAX_TITLE_LENGTH);
  const content = [
    `${label} — ${PLATFORM_NAMES[platform] ?? platform} ${issue.appVersion}`,
    `\`${title}\``,
    // <>로 감싸면 링크 미리보기가 붙지 않는다
    `<https://console.firebase.google.com/v1/appid/project/${projectId}/crashlytics/app/${appId}/issues/${issue.id}>`,
  ].join('\n');

  const url = new URL(webhookUrl);
  // 이 값이 없으면 Discord가 메시지를 저장하지 못해도 오류를 돌려주지 않는다
  url.searchParams.set('wait', 'true');
  const response = await send(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    // 제목에 @everyone 같은 글자가 있어도 멘션하지 않는다
    body: JSON.stringify({ content, allowed_mentions: { parse: [] } }),
  });
  if (!response.ok) {
    const body = (await response.text()).slice(0, 300);
    throw new Error(`Discord HTTP ${response.status}: ${body}`);
  }
}

async function notify(
  label: string,
  { appId, data }: CrashlyticsEvent<{ issue: Issue }>,
): Promise<void> {
  const { issue } = data.payload;
  await postIssue({
    label,
    issue,
    appId,
    projectId: projectID.value(),
    webhookUrl: DISCORD_WEBHOOK_URL.value(),
  });
  logger.info('Crashlytics 이슈 Discord 알림 완료', { appId, issueId: issue.id });
}

const options = { region: 'asia-northeast3', secrets: [DISCORD_WEBHOOK_URL] };

// 이름은 Firebase 콘솔의 알림 설정에 나오는 표현을 따른다

/** 처음 보는 심각한 문제(크래시, 처리되지 않은 오류) */
export const notifyNewFatalIssue = onNewFatalIssuePublished(options, (event) =>
  notify('🚨 새로운 심각한 문제', event),
);

/** 처음 보는 심각하지 않은 문제. 인덱스가 없어 실패한 조회도 여기로 온다 */
export const notifyNewNonfatalIssue = onNewNonfatalIssuePublished(options, (event) =>
  notify('⚠️ 새로운 심각하지 않은 문제', event),
);

/** 처음 보는 ANR (Android) */
export const notifyNewAnrIssue = onNewAnrIssuePublished(options, (event) =>
  notify('⏳ 새로운 ANR', event),
);

/** 짧은 시간에 많은 사용자에게 발생한 문제. 기준은 콘솔의 알림 설정에서 정한다 */
export const notifyVelocityAlert = onVelocityAlertPublished(options, (event) =>
  notify('📈 발생 빈도가 높아진 문제', event),
);

/** 닫은 뒤에 다시 발생한 문제 */
export const notifyRegression = onRegressionAlertPublished(options, (event) =>
  notify('🔁 회귀된 문제', event),
);
