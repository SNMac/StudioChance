# 화면 구현 패턴

여러 화면이 같은 방식으로 만드는 UI를 모은다. 토스트, 바텀시트, 화면을 열기 전 데이터 로딩을 만들거나 고칠 때 읽는다.

## 토스트 알림

- 짧은 알림은 `showAppToast(context, message)`(`commons/widgets/app_toast.dart`)를 쓴다. `ScaffoldMessenger.showSnackBar`를 직접 부르면 화면 위에 열린 바텀시트에 가려진다 (구조는 `ToastHost` 주석)

## 모달 시트 패턴

- `DraggableScrollableSheet`는 쓰지 않는다 — 내부 gesture tracking이 `BottomSheet.onClosing → Navigator.pop`을 독립 호출해 `GestureDetector`/`Listener`로 막을 수 없다
- 두 detent 시트: `showModalBottomSheet(isScrollControlled: true, enableDrag: false)` + `LayoutBuilder` + `AnimationController(lowerBound: initialSize, upperBound: 1.0)` (구현 예시: `reservation_detail_modal.dart`)
  - 드래그는 `Listener.onPointerMove`에서 `_controller.value`를 직접 조작, 스냅은 `onPointerUp`에서 `animateTo`, dismiss는 `Navigator.pop()` 직접 호출
  - `lowerBound`는 반드시 `initialSize` — `0.0`이면 dismiss 중 Column overflow가 난다
- 모드 전환 간 스크롤 위치 보존: `Stack + Positioned.fill + Offstage` × 2 + 모드별 독립 `ScrollController`. 전환 전(setState 이전) `_syncScrollPosition()` 호출

## 화면 전환 전 데이터 로딩 패턴

화면/모달을 열기 전에 데이터를 조회할 때 (구현 예시: `home_screen.dart` `_onAddReservation`):
- 탭 즉시 `_isLoading = true`로 중복 호출을 막고, fetch와 동시에 1초 `Timer`를 시작해 만료되면 `_showOverlay = true`로 `LoadingOverlay`(Stack 최상단, Scaffold 전체를 덮음)를 띄운다
- 1초를 기다리는 이유: 바로 띄우면 캐시 히트처럼 빠른 응답에서도 오버레이가 깜빡인다. 느릴 때만 보이게 한다
- 완료·오류 모두 `finally`에서 타이머 취소와 두 플래그 reset. 화면 전환은 `finally` 이후에 한다
- `dispose()`에서 타이머를 취소한다
