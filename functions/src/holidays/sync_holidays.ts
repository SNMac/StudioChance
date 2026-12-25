import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions/v2';
import { defineSecret } from 'firebase-functions/params';
import { onSchedule } from 'firebase-functions/v2/scheduler';

import { fetchOfficialYear } from './fetch_official_year.js';
import { HolidayDays } from './holiday_days.js';
import { HolidayYearDoc, planHolidayWrites } from './plan_holiday_writes.js';
import { predictHolidays } from './predict_holidays.js';

/** 공공데이터포털 특일 정보 API 인증키. dev·prod 각각 `firebase functions:secrets:set`으로 넣는다. */
const DATA_GO_KR_SERVICE_KEY = defineSecret('DATA_GO_KR_SERVICE_KEY');

/** 공식 공휴일을 조회하는 범위 (올해 기준). 작년은 최초 배포 때 지난 예약 수정에 대비해 채운다. */
const OFFICIAL_YEAR_OFFSETS = [-1, 0, 1, 2];

/**
 * 예측 공휴일로 채우는 마지막 연도 — `korean-lunar-calendar`가 양력 2050-12-31까지만 지원한다.
 * 올해부터 이 연도까지 채우며, 2051년 이후 예약은 공휴일 여부를 확인할 수 없다.
 */
const PREDICTED_LAST_YEAR = 2050;

const KST_OFFSET_MS = 9 * 60 * 60 * 1000;

/**
 * 매일 04:00 KST. dev는 10분 늦게 시작한다 — 같은 초에 시작하면 두 프로젝트의 요청이 합쳐져
 * 공공데이터포털의 초당 요청 한도를 넘는다 (#114). `GCLOUD_PROJECT`는 배포할 때 CLI가 넣는다.
 */
const SCHEDULE = process.env.GCLOUD_PROJECT === 'studio-chance' ? '10 4 * * *' : '0 4 * * *';

/**
 * 매일 새벽 `holidays/{year}` 공휴일 달력을 동기화한다 (ADR-0001·0002).
 *
 * 공식 공휴일을 받지 못한 연도가 있으면 실패로 끝내 Cloud Scheduler가 다시 실행하게 한다.
 * data.go.kr 연결 시간 초과는 한 실행 안에서 다시 시도해도 풀리지 않았다 (#114). 외부로 나가는
 * IP가 인스턴스마다 달라 생기는 문제로 보고, 한가한 인스턴스가 사라지는 시간(최대 15분)보다
 * 길게 기다려 새 인스턴스에서 실행되게 한다.
 *
 * 배포 직후에는 다음 날 새벽까지 데이터가 없으므로, Cloud Scheduler 콘솔에서 이 작업을
 * 한 번 "강제 실행"해야 한다.
 */
export const syncHolidays = onSchedule(
  {
    schedule: SCHEDULE,
    timeZone: 'Asia/Seoul',
    region: 'asia-northeast3',
    secrets: [DATA_GO_KR_SERVICE_KEY],
    // 요청 간격만 약 10초이고 429 대기가 더해질 수 있어 기본값(60초)보다 늘린다
    timeoutSeconds: 180,
    // 20분·40분·60분(기본 최댓값)·60분·60분 뒤. 5회가 Cloud Scheduler의 최댓값이다
    retryCount: 5,
    minBackoffSeconds: 20 * 60,
  },
  async () => {
    // 서버 시계는 UTC라 1월 1일 0~9시에 작년으로 계산되지 않도록 KST로 연도를 구한다
    const thisYear = new Date(Date.now() + KST_OFFSET_MS).getUTCFullYear();
    const officialYears = OFFICIAL_YEAR_OFFSETS.map((offset) => thisYear + offset);

    const official = new Map<number, HolidayDays>();
    for (const year of officialYears) {
      try {
        official.set(year, await fetchOfficialYear(DATA_GO_KR_SERVICE_KEY.value(), year));
      } catch (error) {
        // 일부 월만 받은 채로 교체하면 공휴일이 사라지므로 그 연도는 이번에 건너뛴다
        logger.error('공식 공휴일 조회 실패 — 기존 문서를 유지한다', {
          year,
          error: describeError(error),
        });
      }
    }

    const predicted = new Map<number, HolidayDays>();
    for (let year = thisYear; year <= PREDICTED_LAST_YEAR; year++) {
      const days = predictHolidays(year);
      if (days) predicted.set(year, days);
    }

    const db = getFirestore();
    const years = [...new Set([...officialYears, ...predicted.keys()])];
    const snapshots = await db.getAll(...years.map((year) => db.doc(`holidays/${year}`)));
    const existing = new Map<number, HolidayYearDoc>();
    snapshots.forEach((snapshot, index) => {
      if (snapshot.exists) existing.set(years[index], snapshot.data() as HolidayYearDoc);
    });

    const writes = planHolidayWrites({ existing, official, predicted });
    if (writes.length === 0) {
      logger.info('공휴일 달력 변경 없음', { years });
    } else {
      const batch = db.batch();
      for (const { year, days, source } of writes) {
        batch.set(db.doc(`holidays/${year}`), {
          days,
          source,
          syncedAt: FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      logger.info('공휴일 달력 갱신', {
        writes: writes.map(({ year, source }) => ({ year, source })),
      });
    }

    // 받은 연도와 예측은 저장한 뒤에 실패를 알린다
    const failedYears = officialYears.filter((year) => !official.has(year));
    if (failedYears.length > 0) {
      throw new Error(`공식 공휴일을 받지 못한 연도가 있다: ${failedYears.join(', ')}`);
    }
  },
);

/**
 * 로그용 오류 설명. Error 객체는 구조화 로그에서 {}로 직렬화되므로 문자열로 꺼낸다.
 * fetch는 네트워크 실패를 모두 "fetch failed"로 던지고 실제 원인(연결 시간 초과 등)을
 * `cause`에 담으므로 함께 남긴다.
 */
function describeError(error: unknown): string {
  if (!(error instanceof Error)) return String(error);
  const cause = error.cause;
  if (cause === undefined) return error.message;
  const code = (cause as { code?: unknown }).code;
  const causeText = cause instanceof Error ? cause.message : String(cause);
  return `${error.message} (cause: ${code ? `${String(code)} ` : ''}${causeText})`;
}
