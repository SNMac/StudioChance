import assert from 'node:assert/strict';
import { test } from 'node:test';

import { fetchOfficialYear } from './fetch_official_year.js';

/** 매월 1일이 공휴일인 정상 응답 */
function okResponse(url: string): Response {
  const params = new URL(url).searchParams;
  const locdate = Number(`${params.get('solYear')}${params.get('solMonth')}01`);
  return Response.json({
    response: {
      header: { resultCode: '00', resultMsg: 'NORMAL SERVICE.' },
      body: { items: { item: { dateName: '공휴일', isHoliday: 'Y', locdate } } },
    },
  });
}

function rateLimitedResponse(): Response {
  return new Response('LIMITED_NUMBER_OF_SERVICE_REQUESTS_PER_SECOND_EXCEEDS_ERROR', {
    status: 429,
  });
}

/** 실제로 기다리지 않고 `sleep`한 만큼만 흐르는 시계. 응답은 즉시 온다. */
function fakeApi(respond: (url: string, callIndex: number) => Response) {
  let now = 0;
  const requestedAt: number[] = [];
  return {
    requestedAt,
    deps: {
      fetch: async (url: string) => {
        requestedAt.push(now);
        return respond(url, requestedAt.length - 1);
      },
      sleep: async (ms: number) => {
        now += ms;
      },
    },
  };
}

test('응답이 빨라도 어느 1초 구간에서든 5건까지만 요청한다', async () => {
  const api = fakeApi(okResponse);

  // 연도가 바뀌는 경계에서도 간격이 유지돼야 한다
  await fetchOfficialYear('key', 2026, api.deps);
  await fetchOfficialYear('key', 2027, api.deps);

  const busiest = Math.max(
    ...api.requestedAt.map(
      (start) => api.requestedAt.filter((at) => at >= start && at < start + 1000).length,
    ),
  );
  assert.ok(busiest <= 5, `1초에 ${busiest}건 요청했다`);
});

test('초당 한도 초과(429)를 받으면 1초 이상 기다렸다가 같은 달을 다시 요청한다', async () => {
  const api = fakeApi((url, index) => (index === 4 ? rateLimitedResponse() : okResponse(url)));

  const days = await fetchOfficialYear('key', 2026, api.deps);

  assert.equal(Object.keys(days).length, 12);
  assert.ok(api.requestedAt[5] - api.requestedAt[4] >= 1000);
});

test('429가 계속되면 일부 월만 돌려주지 않고 예외를 던진다', async () => {
  const api = fakeApi((url, index) => (index < 3 ? okResponse(url) : rateLimitedResponse()));

  await assert.rejects(fetchOfficialYear('key', 2026, api.deps), /HTTP 429 \(2026-4\)/);
});

test('다시 요청해도 소용없는 오류는 바로 예외를 던진다', async () => {
  const api = fakeApi(() => new Response('SERVICE_KEY_IS_NOT_REGISTERED_ERROR', { status: 401 }));

  await assert.rejects(fetchOfficialYear('key', 2026, api.deps), /HTTP 401/);
  assert.equal(api.requestedAt.length, 1);
});

test('다시 보내는 요청까지 요청마다 시간 제한을 새로 건다', async () => {
  const api = fakeApi((url, index) => (index === 4 ? rateLimitedResponse() : okResponse(url)));
  const signals: AbortSignal[] = [];

  await fetchOfficialYear('key', 2026, {
    ...api.deps,
    fetch: (url, { signal }) => {
      signals.push(signal);
      return api.deps.fetch(url);
    },
  });

  assert.ok(signals.every((signal) => signal instanceof AbortSignal));
  assert.equal(new Set(signals).size, 13);
});

test('요청이 시간 초과되면 그 연도를 포기하고 예외를 던진다', async () => {
  const api = fakeApi((url, index) => {
    if (index === 3) throw new DOMException('시간 초과', 'TimeoutError');
    return okResponse(url);
  });

  await assert.rejects(fetchOfficialYear('key', 2026, api.deps), { name: 'TimeoutError' });
  assert.equal(api.requestedAt.length, 4);
});
