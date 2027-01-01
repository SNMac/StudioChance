import { FieldValue, type Firestore } from 'firebase-admin/firestore';

import { describeError } from './describe_error.js';
import { fetchOfficialYear, type FetchOfficialYearDeps } from './fetch_official_year.js';
import { HolidayDays } from './holiday_days.js';

/**
 * 특일 정보 API가 제공하는 첫 해. 앱의 달력도 이 해부터 다룬다
 * (`data_constants.dart`의 `calendarMinYear`)
 */
export const BACKFILL_FIRST_YEAR = 2004;

/**
 * 한 연도의 처리 결과.
 *
 * - `exists`: 문서가 이미 있어 조회하지 않았다
 * - `empty`: 공휴일이 하나도 없는 응답. 공휴일이 없는 해는 없으므로 API가 제공하지 않는 연도로 본다
 * - `failed`: 한 달이라도 받지 못했다
 * - `fetched`: 받았지만 `execute`가 아니라 저장하지 않았다
 */
export type BackfillResult =
  | { year: number; outcome: 'exists' | 'empty' }
  | { year: number; outcome: 'failed'; error: string }
  | { year: number; outcome: 'fetched' | 'saved'; days: HolidayDays };

/**
 * `holidays/{year}` 문서가 없는 과거 연도를 특일 정보 API에서 받아 공식 공휴일로 저장한다 (ADR-0002).
 *
 * 지난 공휴일은 거의 바뀌지 않아 매일 도는 `syncHolidays`에 넣지 않고 한 번만 실행한다. 받지 못한
 * 연도는 예측으로 채우지 않고 비워 둔다. 예측은 현행 법령으로 계산하므로 과거에는 맞지 않는다.
 */
export async function backfillPastHolidays(
  db: Firestore,
  serviceKey: string,
  { years, execute }: { years: number[]; execute: boolean },
  deps?: FetchOfficialYearDeps,
): Promise<BackfillResult[]> {
  const results: BackfillResult[] = [];
  for (const year of years) {
    results.push(await backfillYear(db, serviceKey, year, execute, deps));
  }
  return results;
}

async function backfillYear(
  db: Firestore,
  serviceKey: string,
  year: number,
  execute: boolean,
  deps?: FetchOfficialYearDeps,
): Promise<BackfillResult> {
  const ref = db.doc(`holidays/${year}`);
  if ((await ref.get()).exists) return { year, outcome: 'exists' };

  let days: HolidayDays;
  try {
    days = await fetchOfficialYear(serviceKey, year, deps);
  } catch (error) {
    return { year, outcome: 'failed', error: describeError(error) };
  }
  if (Object.keys(days).length === 0) return { year, outcome: 'empty' };
  if (!execute) return { year, outcome: 'fetched', days };

  // 조회하는 동안 생긴 문서를 덮어쓰지 않도록 set이 아니라 create로 쓴다
  await ref.create({ days, source: 'official', syncedAt: FieldValue.serverTimestamp() });
  return { year, outcome: 'saved', days };
}
