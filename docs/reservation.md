# 예약 데이터 구조

예약을 저장·조회·이동하는 코드(DataSource·Repository·예약 모달)를 고칠 때 읽는다.

- **Firestore 경로**: `stores/{storeId}/reservations/{reservationId}` (서브컬렉션)
- `platform: ReservationPlatform` enum (`lib/common/enums/reservation_platform.dart`)
- `paymentMethod: PaymentMethod` enum (`lib/common/enums/payment_method.dart`)
- Repository 조회 시 `currentUid` 필요 — StoreSummary의 이름·별명·색상을 본인의 점포 항목 `users/{currentUid}/storeInfos/{storeId}`에서 조회 (ADR-0009)
- color 폴백: `StoreColor.red` (currentUser에게 그 점포 항목이 없을 때)
- 예약 ID는 저장할 때가 아니라 등록 모달을 열 때 만든다. 저장됐는데 응답만 받지 못해 다시 저장해도 같은 문서에 쓴다. 그 사이 다른 멤버가 고친 예약이면 덮어쓰지 않고 `ReservationAlreadyModifiedException`으로 알린다
  - 점포를 바꿔 다시 저장하면 경로가 달라 예약이 두 개가 된다. 드문 경우라 막지 않는다

## 요금 표시

예약 정보 창은 보기만 할 때 요금을 다시 계산하지 않고 저장된 금액을 보여준다. 입금 안내문과 통계가 저장된 금액을 쓰기 때문이다. 창만 다시 계산하면 요금표 스냅샷이 없는 예약이나 요금 계산 방식을 고치기 전에 저장한 예약에서 금액이 서로 달라진다

- 편집할 때만 D12 규칙으로 다시 계산한다
- 계산 내역은 합계가 저장된 금액과 같을 때만 보여준다(`Reservation.savedPriceBreakdown`). 다르면 금액만 보여주고 이유를 알린다
- `ReservationUseCase.updateReservation`은 실제로 저장한 예약을 돌려준다. 창은 저장한 뒤 자기가 보낸 값이 아니라 이 예약을 마지막 저장값(`_saved`)으로 쓴다. 창을 연 뒤 다른 기기에서 점포 요금을 바꿨으면 둘의 금액이 다르다

## 동시 수정

예약을 고치면 편집할 수 있는 필드를 모두 저장한다. 그 사이 다른 멤버가 고친 내용이 사라지지 않도록, 저장 트랜잭션에서 지금 저장된 예약을 예약 창을 열 때의 예약(`original`)과 비교하고 다르면 `ReservationUpdateConflictException`으로 알린다. 점포 수정(D13)과 같은 방식이다

- 비교는 사용자가 입력하는 필드만 한다(`ReservationModel.hasSameInputAs`). 요금·요금표·공휴일 스냅샷은 저장할 때 서버의 값으로 다시 계산한다
- 저장하려는 내용과 이미 같으면 응답만 받지 못해 다시 저장하는 것으로 보고 통과시킨다
- 상세 모달은 연 채로 여러 번 저장할 수 있으므로 `original`로 `widget.reservation`이 아니라 마지막 저장값(`_saved`)을 넘긴다
- 점포 수정과 달리 최신 값을 다시 불러오지 않는다. 고친 내용을 화면에 남겨 두고, 창을 닫고 다시 열도록 안내한다

## 시간이 겹치는 예약

같은 점포·공간에 시간이 겹치는 예약이 있으면 저장하지 않고 `ReservationOverlapException`을 돌려준다. 예약 창이 그래도 저장할지 묻고(`saveConfirmingOverlap`), 저장하겠다고 하면 `allowOverlap: true`로 다시 저장한다. 입금 대기 예약을 여러 건 받아 두고 먼저 입금한 사람으로 확정하는 운영이 있어 막지는 않는다

- 판정 규칙은 `ReservationOverlap`(`reservation.dart`)에 있다. 종료 시각은 이용 시간에 넣지 않고, 예약 취소는 빼고 입금 대기는 넣는다. 공간이 비어 있거나 점포에서 지운 공간의 예약은 화면·요금 계산과 같이 첫 번째 공간의 예약으로 본다(`spaceFor`)
- 수정할 때는 시간·점포·공간을 바꾸거나 취소한 예약을 되살릴 때만 확인한다. 이미 겹친 예약의 메모를 고칠 때마다 묻지 않게 한다
- 겹치는 예약은 서버에서만 조회하고(`Source.server`), 조회하지 못하면 저장하지 않는다. 기기에 있는 예약으로 답하면 겹치는 예약이 없다고 잘못 판단한다
- 조회에 `endTime`·`startTime` 복합 인덱스가 필요하다. 홈 달력의 예약 구독(`watchReservationsByDateRange`, 그 달과 겹치는 예약)도 같은 인덱스를 쓴다. 인덱스가 없는 프로젝트에서는 예약을 등록할 수 없고 홈 달력에 예약이 나오지 않으므로 앱보다 먼저 배포한다
- 두 사람이 동시에 저장하면 둘 다 묻지 않고 저장될 수 있다. 앱의 Firestore 트랜잭션은 쿼리를 할 수 없어 확인과 저장을 하나로 묶지 못한다
- 공간 목록을 받기 전에는 저장할 수 없다. 점포를 바꾼 직후에 저장하면 고르지 않은 공간의 예약이 되기 때문이다

## 점포 이동

예약은 점포 서브컬렉션에 있으므로 점포를 바꾸면 `update`가 아니라 **이동**이다.
`updateReservation`의 `original`과 점포가 다르면 `moveReservation`이 트랜잭션으로 원래 문서를 지우고 새 점포에 같은 id로 만든다

- Rules는 작성자를 검사한다. 등록할 때는 `writerId`가 본인이어야 하고, 고칠 때는 바꿀 수 없다
- 작성자(`writerId`/`writerRole`)는 옮긴 사람과 새 점포에서의 역할로 바뀐다. 새 점포 멤버가 아니면 `ReservationPermissionDeniedException`
- 원래 문서가 없고 새 점포에 있으면 이미 옮겨진 것이다. 작성자와 입력한 내용이 저장하려는 것과 같을 때만, 옮겼는데 응답만 받지 못해 다시 저장하는 것으로 보고 통과시킨다. 다르면 다른 멤버가 먼저 옮겼거나 옮긴 뒤에 고친 것이므로 `ReservationUpdateConflictException`으로 알린다
  - 이때는 창을 열 때의 예약(`original`)과 비교하지 않는다. 옮긴 뒤에 그 내용이면 다른 멤버가 되돌린 것일 수 있다
  - 응답을 받지 못한 뒤 내용을 더 고쳐 저장해도 충돌로 알린다. 다른 멤버가 고친 것과 구별할 수 없다
- 예약을 삭제할 때 그 점포에 예약이 없으면 `ReservationNotFoundException`으로 알린다. 옮겼는데 응답만 받지 못한 상세 모달은 원래 점포에서 지우려 하므로, 알리지 않으면 새 점포에 남은 예약을 지운 것으로 보인다
- `createdAt`은 원래 값 유지, 요금은 새 점포의 현재 요금표 적용 (D12)
- 상세 모달은 모달을 연 채 이동할 수 있으므로 삭제·안내문·권한 판단에 `widget.reservation`이 아니라 마지막 저장값(`_saved`)을 쓴다
