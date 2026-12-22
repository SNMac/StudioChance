# 알림을 받을 기기는 FID 문서 하나로 저장하고 소유자는 한 명이다

FCM이 registration token을 deprecated 처리하고 Firebase Installation ID(FID)를 권장하므로 알림 대상을 FID로 바꾼다. 저장 위치도 사용자별 토큰 배열(`users/{uid}/private/fcm`)에서 최상위 컬렉션 `fcmInstallations/{fid} = { uid, updatedAt }`로 옮긴다. 문서 ID가 FID이므로 앱 설치 하나에 문서가 하나뿐이고, 소유자(`uid`)도 한 명뿐이다.

배열을 버리는 이유는 FID가 계정이 바뀌어도 그대로이기 때문이다. registration token은 로그아웃할 때 지우면 다음 등록에서 새 값이 나왔으므로, 예전 계정에 남은 토큰은 죽은 값이었다. FID는 `unregister()` 뒤에 다시 등록해도 같은 값이다. 배열이었다면 로그아웃 정리에 한 번 실패한 기기의 FID가 두 계정에 함께 들어가고, 예전 계정의 알림이 지금 기기를 쓰는 사람에게 계속 간다. 문서가 하나면 새 계정이 등록하면서 덮어쓰므로 소유자가 옮겨 가고 끝난다.

소유자를 옮기려면 Rules가 남의 문서를 덮어쓰는 것을 허용해야 한다. 쓰는 값이 본인 `uid`일 때만 허용하므로 다른 사람에게 알림을 떠넘길 수는 없다. 남의 FID를 아는 사람은 그 기기로 가는 알림을 끊을 수 있지만, FID는 소유자만 읽을 수 있고, 끊은 사람에게 알림 내용이 가지도 않으며, 앱을 다시 켜면 소유자가 돌아온다.

등록은 `NotificationController` 한 곳에서만 한다. `onRegistered`를 먼저 구독하고 `register()`를 부르면, 이미 등록된 기기여도 SDK가 FID를 다시 보내므로 앱을 켤 때마다 문서가 갱신된다. 로그아웃은 마지막으로 받은 FID의 문서를 지우고 `unregister()`를 부른다. 이 가운데 알림을 실제로 멈추는 것은 문서 삭제다. FCM 자동 초기화가 켜져 있어, 로그아웃한 채 앱을 다시 켜면 SDK가 같은 FID로 스스로 다시 등록한다.

FCM이 `messaging/installation-id-not-registered`로 답한 FID는 발송한 함수가 문서를 지운다. 계정 삭제는 본인 `uid`의 문서를 모두 지우고, 그 뒤 다른 기기의 남은 세션이 다시 만든 문서는 `purgeDeletedUsers`가 지운다.

기존 토큰은 옮기지 않고 버린다. 정식 출시 전이라 앱을 새로 설치하면 다시 등록된다.

## Considered Options

- **사용자별 FID 배열 유지**: 바꿀 곳이 가장 적지만, 위에서 말한 대로 같은 FID가 두 사용자에게 들어갈 수 있다.
- **사용자별 배열 + 중복을 지우는 Function**: 정리되기 전까지 잘못 보내는 구간이 남고, FID로 모든 사용자를 찾으려면 컬렉션 그룹 인덱스가 필요하다.

## Consequences

- 발송할 때 `where('uid', 'in', ...)`로 기기를 찾는다. 한 번에 30명까지만 조회할 수 있어 나눠서 조회한다.
- 오프라인에서 로그아웃하면 문서를 지우지 못해, 다른 계정이 그 기기에서 로그인할 때까지 예전 계정의 알림이 계속 온다. 밀린 삭제는 같은 계정이 다시 로그인해야 전송된다. 그래도 로그아웃은 막지 않고 5초까지만 기다린다. 이때 `unregister()`는 부르지 않는다. SDK가 실패한 해제를 뒤에서 계속 재시도하는 동안 다음에 로그인한 계정의 등록이 밀리거나, 뒤늦게 성공한 해제가 그 등록을 풀 수 있기 때문이다.
- 오래된 문서를 `updatedAt`으로 정리하는 작업은 두지 않는다. Android는 270일 동안 쓰지 않으면 FCM이 등록을 만료시켜 발송 실패로 지워진다. 자동 만료가 없는 iOS는 필요해지면 다룬다.
- FID 등록을 켜면(`firebase_messaging_installation_id_enabled`, `FirebaseMessagingInstallationIdEnabled`) `getToken()`과 `deleteToken()`은 실패한다. 두 방식을 함께 쓸 수 없다.
