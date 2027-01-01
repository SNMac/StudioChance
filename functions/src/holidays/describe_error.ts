/**
 * 로그용 오류 설명. Error 객체는 구조화 로그에서 {}로 직렬화되므로 문자열로 꺼낸다.
 * fetch는 네트워크 실패를 모두 "fetch failed"로 던지고 실제 원인(연결 시간 초과 등)을
 * `cause`에 담으므로 함께 남긴다.
 */
export function describeError(error: unknown): string {
  if (!(error instanceof Error)) return String(error);
  const cause = error.cause;
  if (cause === undefined) return error.message;
  const code = (cause as { code?: unknown }).code;
  const causeText = cause instanceof Error ? cause.message : String(cause);
  return `${error.message} (cause: ${code ? `${String(code)} ` : ''}${causeText})`;
}
