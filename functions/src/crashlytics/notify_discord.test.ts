import { test } from 'node:test';
import assert from 'node:assert/strict';

import { postIssue } from './notify_discord.js';

const issue = {
  id: 'issue-1',
  title: 'package:studio_chance/a.dart - A.b',
  subtitle: 'FlutterError - 홍길동 010-1234-5678',
  appVersion: '1.0.0 (3)',
};

/** Discord에 보낸 요청을 모으고 `status`로 응답한다 */
function discord(status = 200) {
  const sent: { url: URL; body: { content: string; allowed_mentions: unknown } }[] = [];
  return {
    sent,
    send: async (url: URL, init: RequestInit) => {
      sent.push({ url, body: JSON.parse(init.body as string) });
      return new Response(status === 200 ? '{}' : 'Unknown Webhook', { status });
    },
  };
}

function post(send: ReturnType<typeof discord>['send'], overrides: Partial<typeof issue> = {}) {
  return postIssue({
    label: '새로운 심각한 문제',
    issue: { ...issue, ...overrides },
    appId: '1:123:android:abc',
    projectId: 'studio-chance',
    webhookUrl: 'https://discord.example/api/webhooks/1/token',
    send,
  });
}

test('오류 종류·플랫폼·버전·제목과 콘솔 링크를 보낸다', async () => {
  const { sent, send } = discord();

  await post(send);

  assert.equal(sent.length, 1);
  assert.equal(
    sent[0].body.content,
    [
      '새로운 심각한 문제 — Android 1.0.0 (3)',
      '`package:studio_chance/a.dart - A.b`',
      '<https://console.firebase.google.com/v1/appid/project/studio-chance/crashlytics/app/1:123:android:abc/issues/issue-1>',
    ].join('\n'),
  );
});

test('사용자 정보가 섞일 수 있는 예외 메시지는 보내지 않는다', async () => {
  const { sent, send } = discord();

  await post(send);

  assert.doesNotMatch(JSON.stringify(sent[0].body), /홍길동|010-1234-5678/);
});

test('제목이 길어도 Discord 한도 안에서 보내고 아무도 멘션하지 않는다', async () => {
  const { sent, send } = discord();

  await post(send, { title: `@everyone ${'가'.repeat(5000)}` });

  assert.ok(sent[0].body.content.length <= 2000);
  assert.deepEqual(sent[0].body.allowed_mentions, { parse: [] });
});

test('Discord가 저장하지 못하면 실패로 끝낸다', async () => {
  const { sent, send } = discord(404);

  await assert.rejects(post(send), /Discord HTTP 404: Unknown Webhook/);
  // wait가 없으면 저장하지 못해도 오류가 오지 않는다
  assert.equal(sent[0].url.searchParams.get('wait'), 'true');
});
