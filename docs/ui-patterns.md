# 화면 구현 패턴

여러 화면이 같은 방식으로 만드는 UI를 모은다. 여러 줄 문구, 고정 폭 숫자, 토스트, 바텀시트, 화면을 열기 전 데이터 로딩, 불러오지 못했을 때의 안내를 만들거나 고칠 때 읽는다.

## 여러 줄 문구의 줄바꿈

Flutter는 한글을 글자 단위로 줄바꿈하고, 단어 단위로 바꾸는 옵션이 없다. 그래서 한글 옆에 보이지 않는 문자 ZWJ(`U+200D`)를 넣어 단어 중간에서 줄이 바뀌지 않게 한다.

- 두 줄 이상이 될 수 있는 앱의 문구는 `Text` 대신 `AppText`(`commons/widgets/app_text.dart`)를 쓴다
  - 기준: 폭 360dp 화면에서 글자 크기를 최대 배율(`maxTextScaleFactor`)로 키웠을 때 두 줄 이상이 되거나, 문구에 `\n`이 있다
  - 한 줄로 끝나는 라벨과 `maxLines: 1`인 글은 `Text`를 그대로 쓴다
- `showCustomAlertDialog`, `showAppToast`, `GroupedFormCaption`은 안에서 적용하므로 원문을 그대로 넘긴다
- 메모와 입금·확정 안내문에는 입력하는 곳과 미리 보는 화면 모두 적용하지 않는다. 사용자가 쓰거나 복사해 보내는 글이라 ZWJ가 섞이면 안 된다
- 길게 눌러 복사할 수 있는 동의 안내문(`ConsentNoticeBody`)도 복사한 글에 ZWJ가 섞이지 않게 `Text`를 쓴다
- `AppText`를 쓸 수 없는 곳(`TextSpan`, `TextPainter`)에서는 `toZwjSpan()`을 쓴다. ZWJ를 직접 넣은 문자열을 그리면 자간이 ZWJ에도 붙어 한글 사이만 벌어진다. ZWJ가 들어간 글은 저장·비교·검색·복사할 값에 쓰지 않는다
- '확인해 주세요'의 '주세요' 앞 공백에서도 줄이 바뀌지 않는다. `toZwjSpan()`이 그릴 때만 줄바꿈 없는 공백(`U+00A0`)으로 바꾸므로 원문에는 보통 공백을 쓴다
- ZWJ는 앞뒤 글자 중 하나라도 한글일 때만 넣는다. 영문·주소·오류 코드에 넣으면 `/`나 `-`에서 줄이 바뀌지 못해 오히려 단어 중간에서 끊긴다

## 고정 폭 숫자

Pretendard의 숫자는 기본으로 글자마다 폭이 다르다(`1`이 `4`보다 약 30% 좁다). 폭이 달라 흔들리거나 어긋나는 곳에는 `TextStyle.tabularFigures`(`commons/extensions/text_style_extension.dart`)를 쓴다.

- 쓰는 곳: 보는 동안 값이 바뀌는 숫자(남은 시간, 통계 숫자)와 위아래로 자릿수를 맞춰 보는 값(시간 열, 일시, 금액)
- 쓰지 않는 곳: 문장 속 숫자, 전화번호·주소, 가운데 정렬한 짧은 숫자(달력 날짜, 배지). `1` 양옆이 벌어져 보이므로 테마 전체에 걸지 않는다
- 공용 위젯
  - 안에서 적용한다: `RollingNumberText`, `FormValueCapsule`, `TitleTextLabel`의 `scaleDownToFit: true`
  - 이름이나 주소에도 쓰여 따로 켜야 한다: `TitleNavigationButton`과 `TitleTextField`의 `useTabularFigures`
- `TextPainter`로 글자 폭을 잴 때는 그리는 스타일과 똑같이 적용한다. 빠뜨리면 실제보다 좁게 재어 글자가 넘친다

## 토스트 알림

- 짧은 알림은 `showAppToast(context, message)`(`commons/widgets/app_toast.dart`)를 쓴다. `ScaffoldMessenger.showSnackBar`를 직접 부르면 화면 위에 열린 바텀시트에 가려진다 (구조는 `ToastHost` 주석)

## 모달 시트 패턴

- `DraggableScrollableSheet`는 쓰지 않는다 — 내부 gesture tracking이 `BottomSheet.onClosing → Navigator.pop`을 독립 호출해 `GestureDetector`/`Listener`로 막을 수 없다
- 두 detent 시트: `showModalBottomSheet(isScrollControlled: true, enableDrag: false)` + `LayoutBuilder` + `AnimationController(lowerBound: initialSize, upperBound: 1.0)` (구현 예시: `reservation_detail_modal.dart`)
  - 드래그는 `Listener.onPointerMove`에서 `_controller.value`를 직접 조작, 스냅은 `onPointerUp`에서 `animateTo`, dismiss는 `Navigator.pop()` 직접 호출
  - `lowerBound`는 반드시 `initialSize` — `0.0`이면 dismiss 중 Column overflow가 난다
- 모드 전환 간 스크롤 위치 보존: `Stack + Positioned.fill + Offstage` × 2 + 모드별 독립 `ScrollController`. 전환 전(setState 이전) `_syncScrollPosition()` 호출

## 화면 전환 전 데이터 로딩 패턴

화면/모달을 열기 전에 데이터를 조회할 때 (구현 예시: `home_screen.dart` `_loadSpaceOptionsForModal`):
- 탭 즉시 `_isLoadingForModal = true`로 두고(부르는 쪽이 이 값을 먼저 보고 중복 호출을 막는다), fetch와 동시에 1초 `Timer`를 시작해 만료되면 `_showLoadingOverlay = true`로 `LoadingOverlay`(Stack 최상단, Scaffold 전체를 덮음)를 띄운다
- 1초를 기다리는 이유: 바로 띄우면 캐시 히트처럼 빠른 응답에서도 오버레이가 깜빡인다. 느릴 때만 보이게 한다
- 완료·오류 모두 `finally`에서 타이머 취소와 두 플래그 reset. 화면 전환은 그 뒤에 부르는 쪽(`_onOpenDetailModal`·`_onAddReservation`)이 한다
- `dispose()`에서 타이머를 취소한다

## 불러오지 못했을 때

- 보여줄 것이 하나도 없으면 `LoadFailure`(`commons/widgets/load_failure.dart`)로 알리고 다시 시도하게 한다
- Provider가 예외를 던지면 Riverpod이 자동으로 다시 시도한다(기본 10번, 약 38초). 그동안 `isLoading`은 계속 true이고 `.future`는 완료되지 않으므로, 오류를 바로 알리려면 `isLoading`과 관계없이 `hasError`를 본다
  - 이때의 상태는 `AsyncLoading`이라 `asData`는 이전 값이 있어도 null이고 `when`은 `error`가 아니라 `loading`을 부른다. 이전 값은 `value`로 읽는다
- 로그인한 사용자의 정보(`currentUserProvider`)는 화면에서 `value`로, Provider에서 `watchLatestUser`로 읽는다. `asData`는 다시 읽지 못하면 null이 되어 예약과 점포가 모두 사라지고, 추방된 것처럼 보인다
- 점포 정보(`storeDetailProvider`)는 점포가 없거나 읽을 권한이 없을 때만 null이고, 그 밖의 실패는 오류다. 네트워크 오류만 자동으로 다시 시도한다. 화면에서는 `StoreLoadFailure`(`commons/widgets/store_load_failure.dart`)로 알린다
