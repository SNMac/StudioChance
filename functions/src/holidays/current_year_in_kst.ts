const KST_OFFSET_MS = 9 * 60 * 60 * 1000;

/** 지금의 연도 (KST). 서버 시계는 UTC라 그대로 쓰면 1월 1일 0~9시에 작년으로 계산된다 */
export const currentYearInKst = (): number =>
  new Date(Date.now() + KST_OFFSET_MS).getUTCFullYear();
