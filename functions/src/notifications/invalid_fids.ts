import type { BatchResponse } from 'firebase-admin/messaging';

/**
 * 더는 등록되어 있지 않은 FID를 나타내는 에러 코드.
 * 네트워크 오류·서버 일시 장애는 재시도 가능하므로 여기에 해당하지 않는다.
 *
 * `messaging/invalid-argument`는 FID 자체가 아니라 메시지 전체에 대한
 * 범용 "잘못된 인자" 코드다. `android.notification.channelId` 같은 공유
 * 필드가 잘못되면 배치의 모든 메시지가 이 코드로 실패할 수 있어, 포함할 경우
 * 수신자 전원의 정상 FID가 한 번에 삭제될 위험이 있다. 죽은 FID를 남겨두는
 * 비용(발송 1회 낭비)이 산 FID를 지우는 비용(앱을 다시 켜기 전까지 알림 두절)보다
 * 훨씬 작으므로 제외한다.
 */
const NOT_REGISTERED_CODE = 'messaging/installation-id-not-registered';

/**
 * 전송 결과에서 `fcmInstallations`에서 지워야 할 FID만 골라낸다.
 *
 * `response.responses`의 순서는 입력 `fids`의 순서와 1:1 대응한다.
 */
export function invalidFidsFrom(response: BatchResponse, fids: string[]): string[] {
  return fids.filter(
    (_, index) => response.responses[index]?.error?.code === NOT_REGISTERED_CODE,
  );
}
