---
name: device-smoke
description: 실기기·시뮬레이터에서 앱을 띄워 확인할 때 — 로그인·FCM·OCR 확인, flutter run hot reload, adb·idb 화면 조작. 이슈 체크리스트의 "기기에서 … 확인", 의존성·네이티브 설정을 바꾼 뒤의 동작 확인
---

# 기기 검증

판정은 **로그**로 한다. 스크린샷은 PR에 남길 증거로만 찍는다.
어느 기기·계정을 쓰는지, 기기별 탭 좌표, OCR 예제 이미지 위치는 memory에 있다.

## 앱 띄우기

`ptyrun.py`(이 폴더)가 `flutter run`을 pty 안에서 실행하고 FIFO로 받은 키(`r`·`R`·`q`)를 넘긴다.
UI를 고칠 때마다 재빌드하지 말고 이 러너에 `r`을 보낸다. 기기마다 fifo·로그 파일을 따로 둔다.

```bash
S=<스크래치패드>; mkfifo $S/ios.fifo
nohup python3 .claude/skills/device-smoke/ptyrun.py $S/ios.fifo $S/ios.log \
  fvm flutter run --flavor dev --target lib/main_dev.dart -d <기기 ID> >/dev/null 2>&1 &
timeout 15 sh -c "printf 'r' > $S/ios.fifo"   # 읽는 쪽이 죽어 있으면 FIFO 쓰기가 멈추므로 timeout으로 감싼다
```

- 준비: 로그에 `Dart VM Service`, 로그인 상태면 `기기 등록 완료`
- 시작 로그에 App Check 경고가 있으면 이 기기의 디버그 토큰부터 등록한다 (`docs/operations.md` "App Check 디버그 토큰 등록")
- 로그는 확인 직전에 `wc -c < $S/ios.log > $S/ios.mark`로 위치를 적어 두고 그 뒤만 읽는다.
  ANSI 색은 `LC_ALL=C sed 's/\x1b\[[0-9;]*[A-Za-z]//g'`로 지운다
- 러너가 죽어도 앱은 기기에서 옛 빌드로 계속 돈다. 고친 화면을 보기 전에 그 러너 로그에 `Restarted application`이 찍혔는지 본다.
  `adb` 데몬이 재시작되면 러너가 `Lost connection to device`로 죽으니 다시 띄운다
- 모달이 열린 채 hot reload하면 모달이 예전 콜백을 그대로 쥔다. 콜백 시그니처를 바꿨다면 `R`(hot restart) 후 모달을 다시 연다
- 끝나면 `q`를 보내고 `pgrep -f "ptyrun.py .*ios.fifo"`로 종료를 확인한다

## 화면 조작

- iOS 시뮬레이터: `idb ui describe-all --udid <U>`로 요소의 문구와 좌표(포인트)를 읽고 그 값 그대로 `idb ui tap --udid <U> x y`
  - 시뮬레이터를 재부팅하면 idb 입력이 `dtuhidd connection ... invalidated`로 무시된다 → `idb kill` 후 `idb connect <U>`
- Android: `adb -s <serial> shell input tap x y`. 좌표는 실제 해상도 px
  - 키보드는 앱바의 완료 버튼으로 닫는다. ESC(`keyevent 111`)는 바텀시트 모달을 저장 없이 닫는다
  - 뒤로가기(`keyevent 4`)는 앱을 종료시킬 수 있다. 앱 복귀는 `adb -s <serial> shell monkey -p com.snmac.studio_chance.dev -c android.intent.category.LAUNCHER 1`
- 스크린샷은 줄여서 읽는다: `xcrun simctl io <U> screenshot a.png && sips -Z 1200 a.png`, `adb -s <serial> exec-out screencap -p > a.png && sips -Z 1200 a.png`

## 로그인

- Google 계정 선택 화면은 사용자에게 맡긴다
- 판정: `Google 로그인 성공` → `기기 등록 완료`. 로그아웃은 `기기 등록 삭제 완료 (로그아웃)`

## FCM

1. FID 고르기: 앱 로그의 `FID 앞부분`으로 시작하는 문서를 dev Firestore `fcmInstallations`에서 찾는다. 문서 ID가 FID다 (Firebase MCP `firestore_query_collection`, `uid`로 조회)
2. 보내기: Firebase MCP `messaging_send_message`의 `registration_token`에 FID를 넣어 보낸다 (FCM이 전환 기간 동안 이 필드로 FID도 받는다). 대상은 dev 프로젝트다
3. 앱이 화면에 있을 때와 백그라운드일 때를 각각 본다. 백그라운드로 보내기: iOS `xcrun simctl launch <U> com.apple.Preferences`, Android `adb -s <serial> shell input keyevent KEYCODE_HOME`
4. 판정
   - iOS 표시: `xcrun simctl spawn <U> log show --last 1m --predicate 'process == "SpringBoard"'`에 `Received remote notification on topic`, `Presentable did appear as banner`
   - iOS 탭: 홈 화면에서 배너를 탭하고 `Application foreground launch action for notification response`를 본다. 잠금 화면에서 탭하면 앱이 열리지 않는다
   - Android 표시: `adb -s <serial> shell dumpsys notification --noredact | grep -a -A40 "pkg=com.snmac.studio_chance.dev" | grep -aE "android.title=|android.text="`
   - Android 탭: `adb -s <serial> shell cmd statusbar expand-notifications`로 알림창을 열고 알림을 탭한 뒤 앱이 앞으로 왔는지 본다
5. iOS 시뮬레이터에 오지 않으면 FID보다 `apsd` 연결을 먼저 본다: `--predicate 'process == "apsd"'` 로그에 `userState: Disconnected`나 `bag ... timed out`이 있으면 `xcrun simctl shutdown <U> && xcrun simctl boot <U>`. 재부팅하면 밀린 푸시도 도착한다

## OCR

1. 예제 이미지 넣기: iOS `xcrun simctl addmedia <U> a.png`, Android `adb push a.png /sdcard/Pictures/ocr_1.png` 후 `am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Pictures/ocr_1.png`
2. 예약 추가 버튼 → "스크린샷으로 자동 입력" → 이미지 선택 → 미리보기 "확인"
3. 판정: 앱 로그의 `Gemini 응답` 블록과 채워진 폼. `OCR 분석 실패`에 `App attestation failed`가 있으면 디버그 토큰 미등록이다
4. 모달은 저장하지 않고 "취소"로 닫는다

## PR에 스크린샷 넣기

`gh` 2.108.0부터 있는 `--attach`로 올린다.

1. 지금 본문을 받는다: `gh pr view <N> --json body --jq .body > pr.md`. 스크린샷 표의 칸에 `![설명](./a.png)`을 적는다
2. `gh pr edit <N> --body-file pr.md --attach ./a.png`. 적어 둔 자리가 `https://github.com/user-attachments/assets/...` 주소로 바뀐다. 본문에 적지 않은 파일은 맨 끝에 붙는다
3. 본문을 다시 받아 그 주소를 템플릿 형식 `<img src = "주소" width ="250">`으로 옮기고 `gh pr edit <N> --body-file pr.md`로 한 번 더 고친다
4. PR에 올라간 스크린샷을 모두 받아 한 장씩 지금 화면과 비교한다. 문구와 구성이 전부 같으면 끝이다

## 정리

- 넣은 이미지를 지운다
  - Android: `adb -s <serial> shell rm /sdcard/Pictures/ocr_1.png` 후 `adb -s <serial> shell content delete --uri content://media/external/images/media --where "_display_name='ocr_1.png'"`
  - iOS: 사진 앱에서 삭제한다. "최근 삭제된 항목"은 암호를 요구하므로 30일 뒤 자동 삭제에 맡긴다
- 러너를 종료하고, PR 본문의 검증 항목에 기기·플레이버와 함께 확인한 것과 확인하지 못한 것(iOS 실기기, prod 플레이버 등)을 적는다
