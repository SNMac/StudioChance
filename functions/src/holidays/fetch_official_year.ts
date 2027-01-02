import { setTimeout as sleep } from 'node:timers/promises';

import { logger } from 'firebase-functions/v2';

import { HolidayDays } from './holiday_days.js';
import { parseRestDeInfo, restDeInfoUrl } from './rest_de_info.js';

/**
 * 요청 사이 간격 — 초당 5건까지만 보낸다.
 *
 * 포털은 초당 요청 한도를 넘으면 HTTP 429를 준다. 한도 값은 공개돼 있지 않지만, 간격 없이
 * 48건을 연달아 보내던 때도 dev·prod 중 한쪽만 연결된 날에는 429가 없었다 (#114).
 */
const REQUEST_INTERVAL_MS = 200;

/** 429를 받은 뒤 다시 요청하기까지 기다리는 시간. 초당 한도라 1초만 지나도 풀린다. */
const RATE_LIMIT_RETRY_DELAYS_MS = [1000, 2000, 4000];

/**
 * 요청 하나(본문 수신 포함)를 기다리는 최대 시간.
 *
 * 시간 초과는 그 연도를 바로 포기하게 하므로 `syncHolidays` 한 번에 많아야 4번(연도마다 한 번)
 * 난다. 모두 나도 60초라, 48건의 요청 간격 약 10초를 더해도 함수 제한 시간(180초) 안에
 * 예측 공휴일과 받은 연도를 저장할 수 있다. fetch의 연결 시간 초과(10초)보다는 길게 둬
 * 연결 실패의 원인 코드가 로그에 남게 한다.
 */
const REQUEST_TIMEOUT_MS = 15_000;

/** 테스트에서 네트워크와 시간을 바꿔 끼우기 위한 의존성. */
export interface FetchOfficialYearDeps {
  fetch: (url: string, init: { signal: AbortSignal }) => Promise<Response>;
  sleep: (ms: number) => Promise<unknown>;
}

/** 한 해의 공식 공휴일. 한 달이라도 실패하면 예외를 던진다. */
export async function fetchOfficialYear(
  serviceKey: string,
  year: number,
  deps: FetchOfficialYearDeps = { fetch, sleep },
): Promise<HolidayDays> {
  const days: HolidayDays = {};
  for (let month = 1; month <= 12; month++) {
    const response = await fetchMonth(serviceKey, year, month, deps);
    // 게이트웨이 오류(미등록 키 등)는 HTTP 4xx와 다른 형식의 본문으로 오므로 JSON 파싱 전에 거른다
    if (!response.ok) {
      const body = (await response.text()).slice(0, 300);
      throw new Error(`HTTP ${response.status} (${year}-${month}): ${body}`);
    }
    Object.assign(days, parseRestDeInfo(await response.json()));
  }
  return days;
}

/** 한 달 치 응답. 429면 잠시 뒤 다시 요청하고, 그래도 429면 그 응답을 그대로 돌려준다. */
async function fetchMonth(
  serviceKey: string,
  year: number,
  month: number,
  deps: FetchOfficialYearDeps,
): Promise<Response> {
  const url = restDeInfoUrl(serviceKey, year, month);
  const request = () => deps.fetch(url, { signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS) });
  await deps.sleep(REQUEST_INTERVAL_MS);
  let response = await request();
  for (const delayMs of RATE_LIMIT_RETRY_DELAYS_MS) {
    if (response.status !== 429) break;
    logger.warn('특일 정보 API 초당 요청 한도 초과 — 잠시 뒤 다시 요청한다', {
      year,
      month,
      delayMs,
    });
    await deps.sleep(delayMs);
    response = await request();
  }
  return response;
}
