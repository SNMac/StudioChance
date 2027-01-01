/**
 * 과거 공휴일을 채운다. 프로젝트마다 한 번만 실행한다 (절차: `docs/operations.md`).
 *
 * 처음 한 번 `gcloud auth application-default login`으로 로그인하고 `functions/`에서 실행한다.
 * 특일 정보 API 인증키는 환경 변수 `DATA_GO_KR_SERVICE_KEY`로 넘긴다.
 *
 *   npm run backfill-holidays -- --project studio-chance
 *
 * 받은 공휴일을 보여주기만 하고 저장하지 않는다. 확인한 뒤 `--execute`를 붙여 다시 실행한다.
 */
import { parseArgs } from 'node:util';

import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

import {
  BACKFILL_FIRST_YEAR,
  backfillPastHolidays,
  type BackfillResult,
} from '../holidays/backfill_past_holidays.js';
import { currentYearInKst } from '../holidays/current_year_in_kst.js';

async function main(): Promise<void> {
  const { values } = parseArgs({
    options: {
      project: { type: 'string' },
      execute: { type: 'boolean', default: false },
    },
  });
  const { project, execute } = values;
  // 프로젝트를 생략하면 로그인 정보에 저장된 프로젝트를 쓰게 되어 prod에 쓸 수 있다
  if (!project) throw new Error('--project를 적어야 합니다');
  const serviceKey = process.env.DATA_GO_KR_SERVICE_KEY;
  if (!serviceKey) throw new Error('환경 변수 DATA_GO_KR_SERVICE_KEY에 인증키를 넣어야 합니다');

  const db = getFirestore(initializeApp({ projectId: project }));
  // 올해부터는 syncHolidays가 채운다
  const thisYear = currentYearInKst();
  const years = Array.from(
    { length: thisYear - BACKFILL_FIRST_YEAR },
    (_, index) => BACKFILL_FIRST_YEAR + index,
  );

  console.log(`프로젝트: ${project} · ${years[0]}~${years.at(-1)}년`);
  const results = await backfillPastHolidays(db, serviceKey, { years, execute });
  for (const result of results) console.log(describeResult(result));

  if (!execute) {
    console.log('\n아직 아무것도 저장하지 않았습니다. 저장하려면 --execute를 붙여 다시 실행하세요.');
  }
  if (results.some(({ outcome }) => outcome === 'failed')) {
    console.log('\n받지 못한 연도가 있습니다. 다시 실행하면 저장하지 않은 연도만 조회합니다.');
    process.exitCode = 1;
  }
}

function describeResult(result: BackfillResult): string {
  const { year } = result;
  switch (result.outcome) {
    case 'exists':
      return `${year}: 이미 있음`;
    case 'empty':
      return `${year}: 공휴일이 없는 응답이라 비워 둠`;
    case 'failed':
      return `${year}: 받지 못함 — ${result.error}`;
    case 'fetched':
    case 'saved': {
      const days = Object.entries(result.days)
        .sort(([a], [b]) => a.localeCompare(b))
        .map(([date, names]) => `${date.slice(5)} ${names.join('·')}`);
      const label = result.outcome === 'saved' ? '저장함' : '받음';
      return `${year}: ${label} (${days.length}일) ${days.join(', ')}`;
    }
  }
}

main().catch((error: unknown) => {
  console.error(error instanceof Error ? error.message : error);
  process.exitCode = 1;
});
