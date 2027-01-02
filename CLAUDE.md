# 프로젝트: SpaceManager
> 가제: StudioChance

Firebase, Riverpod, GoRouter, Clean Architecture, MVVM을 사용하는 공간대여업 예약 관리 크로스플랫폼(iOS, Android) 앱입니다.
- Firebase 서비스: Firestore, Authentication, Crashlytics, Cloud Message, Analytics, App Check
- 소셜 로그인: Google, Apple
  - 정식 출시 후 Naver, Kakao 추가 예정
- **출시 상태**: 아직 정식 출시 전 (시점 미정). prod 프로젝트에 실사용자·실데이터가 없다

## 코드 스타일
- Flutter/Dart 사용
- Dart 컨벤션 사용
- 콘솔 출력 시 `logger` 라이브러리 사용
- UI 위젯은 `package:material_ui/material_ui.dart`·`package:cupertino_ui/cupertino_ui.dart`에서 import한다. `package:flutter/material.dart`·`cupertino.dart`는 CI가 막는다 (이유는 `ci.yml`의 해당 단계 주석)
  - 아직 `flutter/material`을 쓰는 서드파티 위젯(현재 `kpostal`)은 `MaterialUiCompatibilityBridge`로 그 위젯만 감싼다
- 글자 크기는 기기 설정을 따르고 `maxTextScaleFactor`로만 제한한다. 고정 크기 UI의 배율 예외는 `MediaQuery.withNoTextScaling` 등으로 그 위젯 범위에만 걸고, 전역을 다시 고정하지 않는다
- 한국어로 커밋 메시지, 주석 작성
- 앱 내에서 ID를 자체 생성할 때는 `uuid` 패키지의 `const Uuid().v4()` 사용 (`DateTime.now().millisecondsSinceEpoch` 금지)

## 마크다운 작성
- 마크다운으로 쓰는 모든 글(저장소 문서, PR·이슈 본문 등)에서 범위를 물결표로 쓸 때는 `\~`로 이스케이프한다
  - GitHub 등 여러 마크다운 렌더러가 `~`로 감싼 부분을 취소선으로 바꾸므로, 한 문단에 `~`가 두 번 나오면 그 사이가 취소선이 된다
  - 렌더러마다 다르게 보이지 않도록 GitHub에 올리지 않는 문서도 같은 규칙을 따른다
  - 예: `약 11~13회, 약 25~30회`는 "13회, 약 25"에 취소선이 그어진다. `약 11\~13회`로 쓴다
  - 백틱 코드 표기 안의 `~`는 그대로 둔다

## 라이브러리 문서 조회
- Deprecated API 사용은 지양 — 항상 최신 권장 API/패턴으로 구현할 것
  - `deprecated_member_use`는 warning이라 `dart analyze`와 CI가 실패한다
  - 의존성은 Dependabot(`.github/dependabot.yml`)이 분기마다 PR을 연다. PR 처리와 분기 수동 점검: `docs/operations.md`
- Context7 MCP가 응답하지 않거나 사용량 초과 등으로 사용 불가한 상태여도 작업을 멈추지 말고, 기존 지식으로 진행할 것. 단, 기존 지식만으로 해결이 어려우면 공식 문서를 별도로 확인할 것

## 아키텍처
Clean Architecture + MVVM. 폴더별 세부 구성은 `lib/`를 직접 본다.
- `lib/common`: 모든 계층이 공유하는 enum·예외·변환기·유틸. 예외는 `common/exceptions/`에 도메인별 파일로 둔다 (D4)
- `lib/constants`: 모든 계층이 공유하는 상수
- `lib/data`: DataSource(Firestore·Gemini 연결)·Data Model·Repository 구현체. Firestore DataSource는 `FirestoreDataSourceBase`를 상속한다
  - 오프라인에서는 조회만 할 수 있다. 사용자가 하는 저장·수정·삭제는 `writeToServer`나 `runTransaction`으로 쓴다 — 일반 쓰기와 `WriteBatch`는 오프라인에서 기기에 쌓였다가 뒤늦게 전송된다
- `lib/domain`: Entity·Repository 인터페이스·UseCase
  - `*_use_case.dart`는 data 계층을 import하지 않는다. data를 import하는 DI 배선은 `*_use_case_provider.dart`에만 둔다 (D5)
  - Repository에 위임만 하는 UseCase도 생략하지 않는다 — Presentation이 Repository를 직접 부르지 않게 한다 (D10)
- `lib/presentation`: 화면별 폴더와 `providers/`(UI 상태). 온보딩·마이페이지가 공유하는 플로우와 공통 위젯은 `commons/`
- `lib/router`: 화면 전환
- 권한의 보안 경계는 Firestore Rules다. UseCase 검증은 더 나은 오류 메시지를 위한 것이다 (D2)
- 사용자 정보는 읽을 수 있는 사람에 따라 나눠 저장한다 (ADR-0009). `users/{uid}`는 로그인한 사용자가 서로 읽으므로 닉네임과 삭제 시각만 두고, 개인정보는 `private/account`에, 점포별 값은 `storeInfos/{storeId}`에 둔다
  - 본인은 `getUser`, 다른 사용자는 `getUserProfile`로 읽는다. 다른 사용자에게 `getUser`를 쓰면 Rules가 거부한다
- 코드 주석의 `(D12)` 같은 번호는 ADR 도입 전 설계 결정이다 → `docs/adr/legacy-decisions.md`. 번호가 붙은 코드의 동작을 바꾸기 전에 그 항목을 읽는다

## 코드 생성
- `freezed` + `json_serializable` + `riverpod_generator` 사용
- Domain Entity: `@freezed` (JSON 없음), Data Model: `@freezed` + `fromJson`
- Provider: `@riverpod` 또는 `@Riverpod(keepAlive: true)` 어노테이션 사용
- 생성 파일(`*.g.dart`, `*.freezed.dart`)은 분석에서 제외됨
- 코드 생성 명령어: `dart run build_runner build --delete-conflicting-outputs`

## 에러 핸들링
- `fpdart`의 `Either<Exception, T>` 패턴 사용 (Use Case 반환 타입)
- `left()` = 실패, `right()` = 성공

## 로그와 Crashlytics
- 릴리스 빌드는 `logger`를 출력하지 않는다. 사용자 기기에서 나는 실패를 알아야 하면 Crashlytics에 남긴다
- 비치명 오류(`NonFatalErrorRecorder.tryRecord`)는 코드·설정·배포를 고쳐야 풀리는 실패만 남긴다. 네트워크·취소·입력 검증·동시 수정 충돌과, 추방·로그아웃으로도 나는 권한 거부는 남기지 않는다
  - 기기에는 최근 8건만 보관되고, 처음 보는 오류마다 Discord 알림이 온다. 흔한 실패를 남기면 고쳐야 할 오류가 묻힌다
  - Firestore·Callable 오류는 `handleFirestoreError`가 남기므로 부른 쪽에서 다시 남기지 않는다
- `Either`에 담기지 않은 예외를 잡았으면 `ActionRunner`처럼 `Zone.current.handleUncaughtError`로도 넘긴다. 잡고 끝내면 Crashlytics에 남지 않는다
- 이름·연락처·예약 내용·uid·문서 ID는 Crashlytics에 넣지 않는다 (ADR-0010). 원래 메시지에 섞일 수 있으면 `RedactedError`로 종류와 코드만 남긴다
- 화면 이동은 `logScreenChanges`가, 액션은 `ActionRunner`가 `CrashContext`에 남긴다. `ActionRunner`를 쓰지 않는 액션은 직접 남긴다
- `logger`는 오류를 처음 잡은 곳에서 `error`·`stackTrace`와 함께 `e`로 남긴다. 실패를 무시하거나 기본값으로 대신하면 `w`로 남긴다

## Either / TaskEither 패턴

- 기본 패턴: `result.fold((error) => left(error), (value) => ...)` (함수형)
- `isLeft()` / `isRight()` + `getLeft().toNullable()!` 명령형 스타일 사용 금지
- `TaskEither` 체이닝: `.flatMap()` → `.run()` 순서
- 불가피한 예외 (FCM 등록 해제처럼 실패를 허용해야 하는 경우): `fold` 내에서 try-catch 허용

## Git 컨벤션
- 브랜치: `feat/#<이슈번호>-<설명>`, `bug/#<이슈번호>-<설명>`, `refactor/#<이슈번호>-<설명>` — 이슈 Type(`Feature`/`Bug`/`Refactor`)에 맞춰 고른다
- 커밋: `<type>: #<이슈번호> - <한국어 설명>`
- 포맷 전용 변경(`dart format`이 손대지 않은 기존 파일까지 재배치한 결과)은 기능 커밋에 섞지 말고 별도 `style:` 커밋으로 분리 — 리뷰 시 실제 변경을 가려내기 어려워짐
  - `dart format`은 디렉터리 전체가 아니라 **수정한 파일만** 지정해서 실행할 것
- 커밋은 하나씩 체크아웃해도 컴파일되는 단위로 만든다: `fvm dart analyze`에 error가 없고, `functions/`를 고쳤으면 `npm run build`가 통과한다. 그래야 되돌리기와 bisect를 커밋 단위로 할 수 있다
- PR을 올리기 전과 머지하기 전에 브랜치를 최신 `develop` 위로 리베이스하고 커밋을 정리해, `develop`에 남길 의미 있는 커밋만 둔다. 리뷰 반영, 오타 수정, 방향을 바꾼 시도처럼 앞 커밋을 고치는 커밋은 그 커밋에 합친다
  - 방법: 고칠 커밋마다 `git commit --fixup=<커밋>` → `git fetch origin` → `GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash origin/develop`. 편집기 없이 합치기와 리베이스가 한 번에 된다
  - 충돌을 풀었으면 커밋마다 컴파일을 다시 확인한다
  - 이미 올린 브랜치는 `git push --force-with-lease`로 올린다
- 기본 브랜치: `develop` (PR 대상). 모든 작업은 `develop`에서 분기해 `develop`으로 머지한다
- `main`은 **출시 브랜치**다. 정식 출시 시점에 `develop`을 `main`에 머지하며, 그 전까지는 건드리지 않는다
  (현재 `main`은 `develop`보다 한참 뒤처져 있는 것이 정상이다)
- Type(이슈·PR 공통): `Feature`, `Bug`, `Refactor` (첫 글자 대문자)
- 이슈 제목: `<Type>/<한국어 설명>` — **이슈번호를 넣지 않는다**(생성 시점엔 번호가 없다)
  - 예: `Feature/마이페이지 실제 디자인으로 재구현`, `Bug/iOS APNs 키 미설정으로 푸시 알림 전부 실패`
- PR 제목: `<Type>/#<이슈번호> <한국어 설명>` — 이슈 제목과 달리 **번호가 들어가고**, 커밋 메시지 형식(`<type>: #N - ...`)과도 다르다
  - 예: `Feature/#41 가입 신청 제출 UI 배선 (점포 확인 화면)`, `Bug/#35 시스템 글자 크기 설정에 따른 레이아웃 깨짐 방지`
- 이슈 본문: `.github/ISSUE_TEMPLATE/issue_template.md`의 **섹션 구성을 그대로 따를 것**
  — `## 📄 이슈 내용`(인용구 한 문단 요약) / `## 📝 상세 내용`(불릿) / `## ✅ 체크리스트`(`- [ ]`), 섹션 사이 `<br>`
- PR 본문: `.github/PULL_REQUEST_TEMPLATE.md`의 **섹션 구성을 그대로 따를 것**
  — `## #️⃣ 연관된 이슈`(`- #N`) / `## 📝 작업 내용`(불릿) / `## 📸 스크린샷`(표), 섹션 사이 `<br>`
  - **UI 변경이 없는 작업이면 스크린샷 섹션을 통째로 생략한다** — 빈 표나 "해당 없음" 같은 문구를 남기지 않는다. 서버·Rules·리팩터링처럼 보여줄 화면이 없는 PR이 적지 않다
  - 스크린샷을 올린 뒤 화면을 고쳤으면 그 화면이 나온 스크린샷을 모두 새로 찍어 바꾼다. 확인 창 뒤 배경에 보이는 화면도 포함한다 (올리는 방법: `device-smoke` 스킬)
  - 저장소가 공개라 스크린샷의 이름·이메일·계좌 정보는 가리고 올린다
- **PR·이슈 본문에 Claude Code 생성 표기를 넣지 않는다** — `🤖 Generated with [Claude Code]...` 꼬리말과 세션 링크 모두. 템플릿에 없는 섹션이고, 세션 링크는 저장소 바깥을 가리켜 리뷰어에게 쓸모가 없다
- 이슈는 GitHub Issues에서 생성 (GitHub ↔ Linear 자동 연동)
- Dependabot PR은 이슈 없이 열리므로 위 커밋·브랜치·PR 제목 컨벤션의 예외다

## 빌드 및 실행
- Flutter SDK 버전은 fvm으로 `.fvmrc`에 고정한다. 이 문서의 `flutter`·`dart` 명령은 `fvm flutter`·`fvm dart`로 실행한다 — PATH의 `flutter`는 프로젝트 버전과 다를 수 있다
  - 버전을 바꿀 때는 `fvm use <버전>`. CI도 `.fvmrc`를 읽으므로 다른 곳은 고치지 않는다
- JDK는 Temurin 25 (CI와 같다). Android 빌드가 쓰는 JDK는 `fvm flutter config --jdk-dir`로 지정한다
- `flutter run --flavor dev --target lib/main_dev.dart` - dev 플레이버 실행 (App Check 항상 Debug Provider)
- `flutter run --flavor prod --target lib/main_prod.dart` - prod 플레이버 실행 (릴리즈: Play Integrity / App Attest)
  - `--flavor` 생략 시 Android 빌드가 APK를 찾지 못하고 실패한다 (productFlavors 정의됨)
- `dart run build_runner build --delete-conflicting-outputs` - 코드 생성
- `dart run build_runner watch` - 코드 생성 (watch 모드)
- `flutter test` - 테스트 실행
- `dart analyze` - 정적 분석

## 테스트 작성 규칙
- 위젯 테스트는 픽셀 크기·색상 hex·폰트 스타일·레이아웃 구조 등 UI 구현 디테일을 직접 assert하지 않음 — 상태 전이·콜백 호출·크래시 방지 등 동작(behavior)만 검증 (UI 리팩터링 시 무관한 테스트가 깨지는 것 방지)
- 예외: 테스트 대상 자체가 색상 팔레트 등 디자인 토큰 lookup table인 경우(`store_color_extensions_test.dart`)는 정확한 값 검증이 불가피하므로 허용
- Either 결과는 `test/helpers/either_expectations.dart`의 `expectRight`·`expectLeft`로 검증한다 — 테스트에서도 `isRight()`·`getRight().toNullable()` 명령형 스타일을 쓰지 않는다 (실패 시 실제 예외·값이 메시지에 찍힌다)
- CI는 서머타임 전환일 계산을 검증하려고 테스트를 `TZ=America/New_York`으로 돌린다. 한국 시간대에서는 서머타임 테스트가 늘 통과하므로 로컬에서는 `TZ=America/New_York fvm flutter test <파일>`로 확인한다

## 폰트 및 디자인
- 기본 폰트: Pretendard (400, 500, 600, 700)
- Material 3 디자인 시스템 사용
- 누를 수 있거나 선택된 것과 통계의 기간별 막대그래프에는 강조색 `Theme.of(context).colorScheme.primary`를 쓰고, 그 위의 글자와 아이콘은 `onPrimary`를 쓴다. 홈·통계 상단 바의 버튼은 `context.label`을 쓴다. `context.systemBlue`는 토요일 날짜에만 쓴다

## 성능 규칙
- `ref.watch(provider)` → 필요한 필드만 `select` 사용 (`ref.watch(provider.select((s) => s.field))`)
- `build()` 내 루프에서 `DateTime.now()` 등 반복 호출 금지 → 루프 밖 `final` 변수로 1회만
- 복수 `ScrollController`를 Map으로 관리 시: `hasClients = false` 감지 → dispose 후 재생성

## 작업별 문서

작업을 시작하기 전에 해당 문서를 읽는다.
- 예약의 저장 위치·점포 이동·점포 색상: `docs/reservation.md`
- 마이페이지·점포 상세·하단 탭바: `docs/my-page.md`
- 여러 줄 문구의 줄바꿈, 고정 폭 숫자, 토스트, 바텀시트, 화면을 열기 전 데이터 로딩, 불러오지 못했을 때의 안내: `docs/ui-patterns.md`

## 중요 사항
- 정식 출시 전이라 prod에 실데이터가 없다 — Firestore 스키마 변경 시 기존 데이터 마이그레이션은 고려하지 않아도 됨
- API Key 관련 문자열은 gitignore 처리되어있는 별도 파일로 분리하고 import하여 사용
- `Future.wait([f1, f2])` — f1, f2의 **반환 타입이 다르면** `List<Object?>`로 추론됨 → 타입별 별도 Future 변수로 분리할 것
  ```dart
  // ❌ Future.wait([StoreModel?, UserModel?]) → List<Object?>
  // ✅ 별도 Future 변수로 시작 후 순차 await (실제로는 병렬 실행)
  final storeF = _storeDataSource.getStore(id);
  final userF = _userDataSource.getUser(uid);
  final store = await storeF;
  final user = await userF;
  ```

## FCM 푸시 알림

- **기기 저장 위치**: 최상위 컬렉션 `fcmInstallations/{fid} = { uid, updatedAt }` (ADR-0008).
  문서 ID가 FID(Firebase Installation ID)이고 기기 하나의 소유자는 한 명이다. 같은 기기에서 다른 계정이 로그인하면 덮어써서 소유자가 옮겨 간다.
  - registration token API(`getToken`·`deleteToken`)는 쓰지 않는다. FID 등록을 켜 두어(AndroidManifest·Info.plist) 부르면 실패한다
  - 등록은 `NotificationController`, 해제는 `NotificationRepository.unregister`(로그아웃) 한 곳에서만 한다. `register()`는 FID를 반환하지 않고 `onRegistered`로 보내므로 구독이 먼저다
- **발송**: Cloud Functions v2 (`functions/`, TypeScript, Node 24, 리전 `asia-northeast3`)
  - `notifyOnStoreUpdate`: `stores/{storeId}` 문서가 수정되면 아래 두 알림을 보낸다. 트리거가 바뀐 필드로 거를 수 없어 수정 1회당 실행 1회가 되도록 함수 하나에 모았다
    - 가입 신청: `waitingMemberById`에 키가 추가되면 해당 점포 ADMIN 전원에게 발송
    - 멤버 구성 변화(관리자 위임·나가기·추방·승인·거절·점포 삭제·점포 복구): 당사자에게 발송. 분류 규칙은 `functions/src/notifications/membership_change.ts`
  - `cascadeStoreDelete`: 기한 전에 지워진 점포(영구 삭제)면 남은 멤버에게 알린다 (아래 "만료 문서 자동 정리")
  - 발송 실패 응답에서 등록이 풀린 FID를 감지해 `fcmInstallations` 문서를 지운다
  - 테스트: `cd functions && npm test` (Node 내장 `node:test`)
  - 배포와 `firebase.json`/`.firebaserc` 준비: `docs/operations.md`
- **수신**: `NotificationController`(`lib/presentation/providers/`)가 `MyApp`에서 watch되어 권한 요청·기기 등록·스트림 구독·딥링크를 담당
  - **포그라운드 표시는 플랫폼별로 경로가 다르다** — Android는 FCM SDK가 표시하지 않으므로 `flutter_local_notifications`로 직접 표시하고, iOS는 시스템이 표시하게 하며 로컬 알림을 띄우지 않는다
  - iOS의 포그라운드 표시 옵션을 끄면 알림이 **아예 보이지 않는다** (이유는 `NotificationController` 주석, 확인 방법은 `docs/operations.md`)
- **Functions와 앱이 공유하는 값**(알림 `data.type`, 채널 ID, 초대 코드 유효 시간 등)은 계약 테스트 `functions/src/contract/shared_constants.test.ts`가 검사한다. 새 공유 값을 만들면 이 테스트에 추가한다

## Callable Cloud Function

- `lookupInviteCode` (`functions/src/invite/`): 초대 코드로 **가입 전 표시 정보만** 조회한다 (D11).
  리전 `asia-northeast3`, `enforceAppCheck: true`, 인증 필수. 응답에 넣으면 안 되는 필드, 실패를 판별 값으로 돌려주는 이유,
  브루트포스 카운터 규칙은 `lookup_invite_code.ts`와 `store_data_source.dart`의 주석에 있다
  - 클라이언트: `cloud_functions` 패키지, `FirebaseFunctions.instanceFor(region: 'asia-northeast3')`.
  - **dev 기기에서 초대 코드 조회가 "권한이 없습니다"로, OCR이 "일시적인 에러가 발생했습니다"로 실패하면** App Check 디버그 토큰 미등록이다. 시작 로그에도 경고가 남는다 → `docs/operations.md`
- `issueInviteCode` (`functions/src/invite/`): 관리자의 초대 코드 발급·재발급. 클라이언트는 Rules상 `inviteInfo`를 `null`로만 쓸 수 있다 (ADR-0006).
  유효한 코드가 남아 있으면 그 코드를 돌려주고, 다른 점포의 코드와 겹치지 않게 고른다. 실패는 `HttpsError`(`permission-denied`·`not-found`)다
- `getServerTime` (`functions/src/time/`): 서버 시각 보정에 쓴다 — 초대 코드 남은 시간, 삭제 예정 점포의 남은 기간과 기한 지난 점포 숨김, 점포 삭제 전 기기 시계 확인. 화면에서는 `serverClockOffsetProvider`(→ `ServerClockUseCase`)로 보는 동안 한 번 구하고 실패하면 기기 시계로 표시한다. 사용자 정보는 삭제 예정 점포가 있을 때만 구한다
- 세 함수 모두 리전 `asia-northeast3`, `enforceAppCheck: true`, 인증 필수

## Firestore 에뮬레이터 테스트

- Rules: `functions/src/rules/*.test.ts` + `@firebase/rules-unit-testing`.
- Functions 쿼리: `functions/src/queries/*.test.ts` + Admin SDK. 실제 Firestore와 결과가 갈릴 수 있는 쿼리와 `recursiveDelete` 동작, Auth 계정 삭제를 검증한다
  - 대상 파일 옆이 아니라 `queries/`에 둔다. `test:unit`이 `invite/` 등의 테스트를 에뮬레이터 없이 통째로 돌리기 때문이다
- 실행: `cd functions && npm run test:emulator` (에뮬레이터 필요) / `npm run test:unit` (불필요) / `npm test` (둘 다).
  - 에뮬레이터는 JDK 25 이상이 필요하다 (firebase-tools 16)
- Rules를 고쳤으면 `npm run test:emulator`를 반드시 돌린다. `fake_cloud_firestore`는 Rules를 적용하지 않는다.
- 앱 DataSource 테스트는 `fake_cloud_firestore`를 쓴다. 에뮬레이터로 옮기지 않은 이유와 다시 판단할 시점은 `test/helpers/fake_firestore_helper.dart` 주석

## 공휴일 달력

- 설계: `docs/adr/0001`(Functions 동기화) · `0002`(예측 공휴일, 연도째 교체) · `0003`(공휴일 스냅샷)
- **`syncHolidays`** (`functions/src/holidays/`): 매일 04:00 KST(dev는 04:10). 연도는 KST로 계산
  - 공식 공휴일을 받지 못한 연도가 있으면 나머지를 저장한 뒤 실패로 끝내고, Cloud Scheduler가 20분 뒤부터 최대 5번 다시 실행한다. 간격을 15분 아래로 줄이지 않는다 (이유는 `sync_holidays.ts` 주석)
  - 공식: 특일 정보 API `getRestDeInfo` 작년\~+2년, 월 단위 12회 호출. 한 달이라도 실패하면 그 연도는 건너뛴다
  - 예측: 올해\~2050년 중 공식이 없는 연도. `korean-lunar-calendar`가 2050년까지만 지원해 그 이후는 문서가 없다 (해가 지날수록 범위가 줄어든다 — ADR-0002)
    — 중국 음력 라이브러리(`lunar-javascript` 등)는 설날이 하루 어긋나는 해가 있어 쓰면 안 된다
  - 과거(2004년\~작년): 매일 동기화하지 않고 `npm run backfill-holidays`(`functions/src/scripts/backfill_holidays.ts`)로 프로젝트마다 한 번 채운다. 과거에는 예측을 쓰지 않는다 (ADR-0002). 절차: `docs/operations.md`
  - 문서 `holidays/{year} = { days: {'yyyy-MM-dd': [이름...]}, source, syncedAt }`. `source`는 덮어쓰기 판단용이며 앱은 읽지 않는다
- 앱의 달력·통계 기간·예약 창의 날짜는 공휴일 달력과 같은 2004\~2050년으로 제한한다(`calendarMinYear`·`calendarMaxYear`). 예약의 퇴실만 2051-01-01 00:00까지 받는다
- **법령이 바뀌면 `predict_holidays.ts`를 고친다** (고칠 곳과 주의할 점은 그 파일 주석)
- 날짜 키 `yyyy-MM-dd` 형식은 서버(`HolidayDays`)·앱(`holidayDateKey`)·스냅샷이 공유한다
- 배포 전 Secret 설정과 첫 배포 직후 수동 실행: `docs/operations.md`

## 만료 문서 자동 정리

- **TTL 정책**은 `firestore.indexes.json`의 `fieldOverrides`(`ttl: true`)에 있다. 만료 후 최대 24시간 안에 지워진다
  - `stores.expiresAt`: 점포 삭제 후 8일. 화면의 기한(`deletedAt` + `storeSoftDeleteDays`일)보다 하루 늦게 둬 TTL이 기한 전에 지우지 않게 한다 (ADR-0007)
  - `inviteLookupAttempts.expiresAt`: 시도 창이 끝나는 시각(`expiresAtOf`)
- **`cascadeStoreDelete`** (`functions/src/stores/`): 점포 문서가 지워지면(TTL·영구 삭제·계정 삭제) `recursiveDelete`로 예약 등 서브컬렉션을 지우고, 멤버·승인 대기자의 점포 항목(`users/{uid}/storeInfos/{storeId}`)을 지운다. TTL은 서브컬렉션을 지우지 않고, 점포 삭제는 점포 항목을 남긴다
  - 점포 ID의 표식(`storeIds/{storeId}`)은 반드시 맨 마지막에 지운다. 점포를 만들 때 함께 쓰며, 표식이 있는 동안 Rules가 같은 ID로 점포를 다시 만들어 남은 예약을 읽는 것을 막는다 (ADR-0013)
- **`purgeDeletedUsers`** (`functions/src/users/`): 매주 월요일 04:30 KST. 삭제한 지 7일(`PURGE_GRACE_DAYS`)이 지났고 작성한 예약이 하나도 남지 않은 삭제된 계정의 문서와 남은 기기 등록을 지운다 (ADR-0005)
  - 만든 지 30일이 지나도록 닉네임을 정하지 않은 계정도 로그인 정보(Auth)까지 지운다 (ADR-0011). 계정을 삭제한 뒤에 남은 로그인 정보나 다시 만들어진 문서도 지운다 (ADR-0005)
- 메일로 받은 계정 삭제 요청은 `npm run delete-account`(`functions/src/scripts/delete_account.ts`)로 처리한다. 점포 정리 규칙은 앱의 `AuthUseCase.delete`와 같아야 하므로 한쪽을 바꾸면 다른 쪽도 바꾼다. 본인 확인을 포함한 절차: `docs/operations.md`
- 지워지기 전까지 기한이 지난 점포가 남아 있으므로 `currentUserProvider`가 서버 시각으로 판정해 그 점포를 점포 목록에서 뺀다 (`User.withoutExpiredStores`). `getStore`는 삭제 예정 점포도 돌려주니 쓰는 쪽이 `Store.isScheduledForDeletion`을 본다
- dev 동작 확인 절차: `docs/operations.md`

## 사용 데이터 수집

- 동의·수집·삭제 설계: `docs/adr/0010`. Analytics 수집은 `ConsentUseCase`의 `startUsageDataCollection`·`stopUsageDataCollection`으로만 켜고 끈다. 직접 켜면 앱 설치 ID가 계정에 남지 않아 철회해도 데이터를 지울 수 없다
- **`deleteAnalyticsData`** (`functions/src/analytics/`): 계정 문서의 `analyticsInstanceIds`에서 사라진 앱 설치 ID마다 Google Analytics에 삭제를 요청한다. 배포 전 준비: `docs/operations.md`

## Firestore Rules / Functions 배포 순서

`firebase deploy --only functions` → `--only firestore:indexes` → `--only firestore:rules` → 앱 배포.
- Rules보다 Functions가 먼저여야 한다. 반대로 하면 Rules만 조여진 구간에서 초대 코드 조회와 발급이 실패한다
- 사용 데이터 수집 동의도 같다. `deleteAnalyticsData`가 없는 동안 철회한 계정의 Analytics 데이터는 지워지지 않는다
- TTL(`firestore:indexes`)보다 `cascadeStoreDelete`가 먼저여야 한다. 반대로 하면 그 사이 지워진 점포의 예약이 고아가 된다
- 점포 생성은 Rules와 앱이 함께 바뀌어야 한다. Rules를 배포한 뒤 앱을 업데이트하기 전까지는 표식을 쓰지 않는 예전 앱에서 점포를 만들 수 없다 (ADR-0013)

## Presentation → Domain 접근 규칙

- 위젯(`ConsumerWidget`, `ConsumerStatefulWidget`)에서 `*_use_case_provider.dart` 직접 `ref.read/watch` 금지
- 위젯 액션이 UseCase 호출을 필요로 하면 `lib/presentation/providers/`에 전용 `@riverpod` Controller(Notifier) 생성하여 위임
  - 본보기: `StoreMembershipController`
- 저장·삭제처럼 한 번에 하나만 해야 하는 액션은 Controller에서 `ActionRunner.runAction`으로 실행한다. 중복 호출을 막고, 처리하는 동안 화면을 떠나도 끝까지 처리한다
  - 화면은 상태의 `isLoading`으로 처리 중 표시만 한다. 저장 중인지를 화면에 따로 두지 않는다
  - 사용자 정보를 다시 읽는 것처럼 화면과 관계없이 해야 하는 일은 `onSuccess`에 둔다
  - 처리를 마친 뒤 화면을 닫거나 다음 화면을 열 때는 `mounted`와 함께 `context.isCurrentScreen`도 본다. 뒤로 가는 애니메이션 동안에는 아직 `mounted`라서 아래 화면까지 닫힌다
- 한 동작에 여러 Repository가 필요하면 UseCase 메서드 하나로 묶는다. Controller 메서드 하나에서 여러 UseCase를 이어 부르지 않는다
  - UseCase가 다른 UseCase를 부르는 것은 이미 있는 도메인 로직을 다시 쓸 때만 한다 (예: `AuthUseCase` → `StoreUseCase`)

## Agent Working Rules

- 최소 수정 우선
- 여러 파일 수정 시 계획 먼저 설명

## Agent skills

### Issue tracker

GitHub Issues(`SNMac/StudioChance`), `gh` CLI 사용. Linear는 자동 연동되므로 직접 쓰지 않는다. See `docs/agents/issue-tracker.md`.

### Triage labels

기본 5개 라벨 그대로 사용 (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context (루트 `GLOSSARY.md` + `docs/adr/`). See `docs/agents/domain.md`.
