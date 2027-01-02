# 운영 절차

배포·디버그 환경 준비처럼 사람이 직접 하는 절차를 모은다. 배포 순서 같은 규칙은 CLAUDE.md에 있다.

## Firebase 프로젝트 설정 파일

`firebase.json`/`.firebaserc`는 gitignore 처리되어 저장소에 없다. 새로 clone한 환경에서 배포하려면 아래 내용을 직접 만든다.
에뮬레이터 테스트(Rules·Functions 쿼리)용 설정은 별도로 추적하는 `firebase.emulator.json`을 쓰므로 이 파일들이 없어도 테스트는 돈다.

```json
// firebase.json (Functions·Rules·웹 문서 배포에 필요한 부분만)
{
  "hosting": {
    "site": "space-manager",
    "public": "public",
    "cleanUrls": true,
    "trailingSlash": false,
    "ignore": ["firebase.json", "**/.*"]
  },
  "emulators": {
    "hosting": { "port": 5055 }
  },
  "firestore": {
    "rules": "firestore.rules",
    "indexes": "firestore.indexes.json"
  },
  "functions": [
    {
      "source": "functions",
      "codebase": "default",
      "ignore": ["node_modules", ".git", "firebase-debug.log", "firebase-debug.*.log"],
      "predeploy": ["npm --prefix \"$RESOURCE_DIR\" run build"]
    }
  ]
}
```

```json
// .firebaserc (-P dev / -P prod 별칭)
{
  "projects": {
    "default": "studio-chance",
    "dev": "studio-chance",
    "prod": "studio-chance-prod"
  }
}
```

## 웹 문서 게시

개인정보 처리방침, 이용약관, 계정 삭제 안내는 `public/`의 HTML이며 prod 프로젝트의 Hosting 사이트 `space-manager`에 올린다.

| 문서 | 주소 |
|---|---|
| 개인정보 처리방침 | `https://space-manager.web.app/privacy` |
| 이용약관 | `https://space-manager.web.app/terms` |
| 계정 삭제 안내 | `https://space-manager.web.app/account-deletion` |

앱과 스토어가 이 주소를 쓰므로 파일 이름을 바꾸지 않는다.

```bash
firebase emulators:start --only hosting   # http://127.0.0.1:5055 에서 확인
firebase deploy --only hosting -P prod
```

- 문서에는 출시하는 앱이 실제로 하는 것만 적는다. 수집 항목, 받는 곳, 보관 기간을 바꾸는 작업은 같은 PR에서 문서도 고친다
- 같은 내용을 여러 곳에 적은 것은 함께 고친다
  - 처리를 맡기는 회사: 처리방침 7번, 이용약관 제14조, 이용약관 제15조의 예시 문구
  - 보관 기간: 처리방침 2·3·5·7번, 계정 삭제 안내
  - 사용 데이터 수집과 스크린샷 전송의 항목·보관 기간·받는 곳: 처리방침 3·7·9번, 앱의 동의 안내문(`consent_notice.dart`)
- **출시하기 전에 채울 것**
  - 처리방침과 이용약관의 시행일: 맨 위의 "정식 출시일"과 맨 아래 변경 이력을 실제 날짜로 바꾼다
  - 처리방침 14번(개인정보 보호책임자)의 전화번호: Play Console에 등록한 번호를 적는다 (#134)
- Analytics 보관 기간은 콘솔(관리 → 데이터 수집 및 수정 → 데이터 보관)의 기본값에 맞춰 적었다: 이벤트 데이터 2개월, 사용자 데이터 14개월, '새 사용자 활동 발생 시 재설정' 켜짐 (2027-01-01 dev·prod 확인). 콘솔에서 바꾸면 문서와 안내문도 고친다
- 출시한 뒤에 고칠 때는 아래 "약관·처리방침 변경"을 따른다

## 약관·처리방침 변경

출시한 뒤에 바꾸는 순서다. 사용자에게 한 약속은 이용약관 제3조와 처리방침 16번에 있다.

1. **알리는 기간을 정한다.** 시행 7일 전부터 알린다. 사용자에게 불리하면 30일 전부터이고 메일도 보낸다. 불리한지 분명하지 않으면 30일로 한다
2. **새 문서를 미리 올린다.** 새 문서를 `public/terms/<새 시행일>.html`(처리방침은 `public/privacy/<새 시행일>.html`)에 쓰고, 맨 위에 시행일, 바꾸는 이유, 바뀌는 내용을 이전 내용과 비교한 표를 넣는다.
   지금 문서의 맨 위에는 바뀌는 날짜와 새 문서의 링크를 넣는다. 게시한 날부터 기간을 센다
3. **메일을 보낸다** (불리한 변경만)
   - 받는 사람은 가입한 사용자 전체다. `firebase auth:export <파일>.csv --format=csv -P prod`로 주소를 받고, 보낸 뒤 파일을 지운다
   - `space_manager@icloud.com`에서 숨은 참조로 보낸다. Apple 전달용 주소에는 Apple Developer에 등록한 이 주소에서 보낸 메일만 도착한다
   - iCloud 메일은 [하루 1,000명, 메일 하나에 500명까지이고 대량 발송을 금지한다](https://support.apple.com/en-us/102198). 사용자가 수백 명이 되면 메일 발송 서비스로 옮기고 처리방침 7번에 그 회사를 더한다
4. **시행일에 바꾼다.** 지금 문서를 `public/terms/<그 문서의 시행일>.html`로 남기고 새 문서를 `public/terms.html`로 옮긴다. 변경 이력에 이전 문서의 적용 기간과 링크를 넣는다
5. **앱을 낸다.** 이용약관은 `ConsentType.terms`의 버전을 올려야 다시 동의받는다 (ADR-0011). 심사를 미리 받아 두고 시행일에 직접 출시한다. 먼저 나가면 아직 시행하지 않은 약관에 동의받게 된다
   - 처리방침은 동의받는 문서가 아니라 앱을 내지 않아도 된다. 다만 동의 안내문(`consent_notice.dart`)에 있는 내용이 바뀌면 안내문도 고쳐 함께 낸다. 보내는 정보·받는 곳·목적이 바뀌었으면 그 동의의 버전도 올린다 (ADR-0010)
   - 예약자 정보를 다시 맡기는 회사가 늘거나 바뀌면 이용약관 제14조가 바뀌므로 다시 동의받는다

## 메일로 받은 계정 삭제 요청

`space_manager@icloud.com`으로 요청을 받은 날부터 **10일 안에** 처리하고 결과를 알린다. 열람·정정·처리정지 요청도 같은 방법으로 본인을 확인한다. 대리인이 요청하면 위임장도 받는다 (처리방침 12번).

1. **계정을 찾는다.** `functions/`에서 실행한다. `--execute`를 붙이기 전에는 아무것도 바꾸지 않는다. 처음 한 번은 `gcloud auth application-default login`으로 로그인한다

   ```bash
   npm run delete-account -- --project studio-chance-prod --email <가입한 주소>
   ```

2. **본인인지 확인한다.** 가입한 주소로 확인 메일을 **새로** 보내고 그 주소에서 답장이 오면 본인으로 본다. 받은 메일에 답장하지 않는다. 보낸 사람 주소는 속일 수 있고, 가입한 주소와 다를 수도 있다
   - 확인 메일에 적을 것: 삭제하면 되돌릴 수 없다는 것, 남는 정보(작성한 예약과 닉네임), 1번에서 나온 점포마다 일어날 일. 다른 멤버가 있는 관리자 점포는 누구에게 위임할지, 영구 삭제할지도 묻는다
   - 답이 없으면 5일 뒤에 한 번 더 보낸다. 10일째까지 답이 없으면 본인을 확인하지 못해 처리하지 못했다고 알리고 끝낸다
3. **지운다.** 답장대로 `--delegate <점포 ID>=<uid>`나 `--delete-store <점포 ID>`를 붙여 다시 실행해 계획을 확인하고, `--execute`를 붙여 지운다
4. **결과를 알린다.** 남는 정보와 기간은 계정 삭제 안내 페이지의 링크로 대신한다. Apple로 로그인하던 사람에게는 기기의 설정에서 SpaceManager의 Apple 로그인 연결을 직접 끊어 달라고 적는다. 스크립트는 끊지 못한다

### Apple에서 이메일을 가린 사람

가입한 주소가 Apple이 만든 전달용 주소(`@privaterelay.appleid.com`이나 `@private.icloud.com`)라, 평소 쓰는 주소로는 1번에서 계정이 나오지 않는다.

- **전달용 주소를 물어본다.** iPhone의 설정 → 맨 위의 이름 → Apple로 로그인 → SpaceManager에 있다. 앱에 로그인되어 있으면 마이페이지 맨 위에도 보인다.
  이름이나 닉네임으로 대신 찾아 주지 않는다. 다른 사람의 계정일 수 있다
- **확인 메일이 가지 않으면** 전달을 꺼 둔 것일 수 있다. 반송되거나 3일 동안 답이 없으면 요청한 주소로 알려, 전달을 다시 켜 달라고 한 뒤 다시 보낸다
- **전달을 켤 수 없으면** 앱에 로그인할 수 있는지 묻고, 할 수 있으면 앱에서 삭제하도록 안내한다.
  그것도 할 수 없으면 아래가 모두 계정과 맞을 때 본인으로 본다. 하나라도 다르면 지우지 않고 이유를 알린다
  - 전달용 주소가 보이는 기기 설정 화면의 캡처. 무작위로 만든 주소이고 앱은 다른 사용자에게 이메일을 보여 주지 않으므로 본인만 볼 수 있다
  - 닉네임, 속한 점포의 이름과 역할. 점포가 없으면 가입한 달
- 신분증은 받지 않는다. 계정에 대조할 정보가 없어 본인인지 알 수 없고 개인정보만 늘어난다

## 예약자의 요청

예약자 정보는 점포가 처리를 맡긴 것이라 운영자가 대신 결정하지 않는다 (이용약관 제13조, 처리방침 4번).

- **예약자가 열람·정정·삭제·처리정지를 요청하면** 예약한 점포에 요청해 달라고 답한다. 점포 연락처는 예약한 플랫폼이나 예약 안내 문자에서 찾도록 안내한다.
  그 사람의 예약이 있는지 찾아보거나 알려 주지 않는다. 본인인지 확인할 방법이 없다
- **점포가 도움을 요청하면** 그 점포의 관리자인지 먼저 확인한다. 방법은 위의 계정 삭제 요청과 같고, 역할은 점포 문서의 `memberById`에서 본다.
  수정과 삭제는 앱에서 할 수 있으므로 방법을 안내하고, 앱에서 할 수 없는 일만 콘솔에서 한다. 그때도 요청받은 예약만 본다

## 스토어 개인정보 신고

콘솔에 입력할 답이다. 실제 등록은 #45(App Store Connect)와 #134(Play Console)에서 한다. 처리방침 2·3·4번과 같은 내용이어야 하므로, 수집 항목을 바꾸면 처리방침과 이 표를 함께 고치고 콘솔에도 다시 제출한다.

사용자가 입력하는 예약자 정보도 신고한다. 입력란이 이름이나 전화번호처럼 정해진 정보를 물으면 그 유형으로 신고해야 한다.

### App Store Connect

- 개인정보 처리방침 URL: `https://space-manager.web.app/privacy`
- 모든 유형을 **사용자와 연결된 데이터**로, **추적에 쓰지 않음**으로 답한다. 광고에 쓰거나 다른 회사의 데이터와 합치지 않는다
- 여기에 없는 유형은 고르지 않는다 ([유형과 목적의 정의](https://developer.apple.com/app-store/app-privacy-details/))

| 데이터 유형 | 앱에서 해당하는 것 | 목적 |
| :-- | :-- | :-- |
| 이름 (Name) | 소셜 계정의 이름, 닉네임, 예약자 이름 | 앱 기능 |
| 이메일 주소 (Email Address) | 가입한 이메일 | 앱 기능 |
| 전화번호 (Phone Number) | 예약자 연락처 | 앱 기능 |
| 실제 주소 (Physical Address) | 점포 주소 | 앱 기능 |
| 결제 정보 (Payment Info) | 점포 입금 계좌. 정의에 은행 계좌번호가 들어 있다 | 앱 기능 |
| 사진 또는 비디오 (Photos or Videos) | 예약 스크린샷. Google이 최대 24시간 보관해 수집에 해당한다 | 앱 기능 |
| 고객 지원 (Customer Support) | 문의 메일 | 앱 기능 |
| 기타 사용자 콘텐츠 (Other User Content) | 예약 내용과 메모, 점포 정보와 안내문 | 앱 기능 |
| 사용자 ID (User ID) | Firebase uid, 소셜 계정의 식별 번호 | 앱 기능 |
| 기기 ID (Device ID) | Firebase 설치 ID, 앱 설치 ID, IDFV | 앱 기능, 분석 |
| 제품 상호 작용 (Product Interaction) | 화면을 연 기록과 사용 시간 (동의한 경우) | 분석 |
| 대략적인 위치 (Coarse Location) | IP 주소로 짐작한 국가·도시 (동의한 경우) | 분석 |
| 충돌 데이터 (Crash Data) | Crashlytics의 오류 기록 | 앱 기능 |
| 기타 진단 데이터 (Other Diagnostic Data) | 앱을 쓰기 시작할 때마다 Crashlytics가 보내는 기록, 서버 접속 기록(IP 주소, User-Agent), App Check 결과, 언어·시간대 | 앱 기능 |
| 기타 데이터 유형 (Other Data Types) | Google 프로필 사진의 주소, 초대 코드를 잘못 입력한 횟수 | 앱 기능 |

### Play Console

데이터 보안 ([유형과 목적의 정의](https://support.google.com/googleplay/android-developer/answer/10787469?hl=ko))

- 전송 중 암호화: 예
- 삭제를 요청하는 방법: 있음. 계정 삭제 URL은 `https://space-manager.web.app/account-deletion`
- 모든 유형을 **수집함, 공유 안 함, 임시 처리 아님**으로 답한다. 받는 회사는 모두 운영자를 대신해 처리하는 서비스 제공업체다
  - Analytics 계정(dev·prod 공통)의 데이터 공유 설정에서 'Google 제품 및 서비스'는 꺼 둔다 (2027-01-01 꺼짐 확인). 켜면 Google이 자기 목적으로도 써서 공유에 해당한다
- '선택'은 모든 사용자가 제공하지 않을 수 있을 때만 고른다

| 데이터 유형 | 앱에서 해당하는 것 | 필수·선택 | 목적 |
| :-- | :-- | :-- | :-- |
| 이름 | 소셜 계정의 이름, 닉네임, 예약자 이름 | 필수 | 앱 기능, 계정 관리 |
| 이메일 주소 | 가입한 이메일 | 필수 | 계정 관리, 개발자 커뮤니케이션 |
| 사용자 ID | Firebase uid, 소셜 계정의 식별 번호, uid로 세는 초대 코드 실패 횟수 | 필수 | 앱 기능, 계정 관리, 사기 예방·보안·규정 준수 |
| 주소 | 점포 주소 | 필수 | 앱 기능 |
| 전화번호 | 예약자 연락처 | 필수 | 앱 기능 |
| 기타 정보 | Google 프로필 사진의 주소 | 필수 | 계정 관리 |
| 사용자 결제 정보 | 점포 입금 계좌 | 선택 | 앱 기능 |
| 대략적인 위치 | IP 주소로 짐작한 국가·도시 | 선택 | 분석 |
| 사진 | 예약 스크린샷 | 선택 | 앱 기능 |
| 기타 사용자 제작 콘텐츠 | 예약 내용과 메모, 점포 정보와 안내문, 문의 내용 | 필수 | 앱 기능 |
| 앱 상호작용 | 화면을 연 기록과 사용 시간 | 선택 | 분석 |
| 비정상 종료 로그 | Crashlytics의 오류 기록 | 필수 | 분석 |
| 진단 | 앱을 쓰기 시작할 때마다 Crashlytics가 보내는 기록, 서버 접속 기록(IP 주소, User-Agent), App Check 결과, 언어·시간대 | 필수 | 앱 기능, 분석, 사기 예방·보안·규정 준수 |
| 기기 또는 기타 ID | Firebase 설치 ID(필수), 앱 설치 ID와 광고 ID(동의한 경우) | 필수 | 앱 기능, 분석 |

그 밖의 항목

- 개인정보 처리방침 URL: App Store와 같다
- 광고 ID: 사용함, 용도는 분석. Analytics가 동의한 사용자의 광고 ID를 모은다
- 앱에 광고가 있는지: 아니요 (#136에서 광고를 넣으면 바꾼다)
- 대상 연령: 18세 이상

## Cloud Functions 배포

- `firebase deploy --only functions -P dev` / `-P prod` (Blaze 요금제 필요)
- Rules는 `firebase deploy --only firestore:rules -P dev` / `-P prod`
- 인덱스와 TTL 정책은 `firestore.indexes.json`에 있고 `firebase deploy --only firestore:indexes -P dev` / `-P prod`로 배포한다.
  dev 콘솔이나 오류 링크로 만든 인덱스는 `firebase firestore:indexes -P dev`로 내보내 이 파일에 반영한다.
  파일에 없는 인덱스가 프로젝트에 있으면 배포가 지울지 묻는다 — 콘솔에서 만든 것이면 먼저 이 파일에 옮긴다
- **인덱스를 빠뜨렸는지 알아차리기**: 인덱스가 없는 조회는 `failed-precondition` 오류로 실패하고, 앱이 Crashlytics에 비치명적 오류로 남긴다. 메시지에 `The query requires an index`와 만드는 링크가 있다.
  처음 생겼을 때 Discord로 알림이 온다 (아래 "Crashlytics 알림")
- **배포 전 Secret 설정**(dev·prod 각각, 최초 1회): `firebase functions:secrets:set DATA_GO_KR_SERVICE_KEY -P dev`
- **Google Analytics 속성 번호**: `functions/.env.<프로젝트 ID>`의 `GA_PROPERTY_ID`. 비밀 값이 아니라 저장소에 둔다. Firebase 콘솔 → 프로젝트 설정 → 통합 → Google Analytics에서 볼 수 있다
- **`deleteAnalyticsData` 배포 전 준비**(dev·prod 각각, 최초 1회): 아래 "Analytics 데이터 삭제"
- **Discord 웹훅 등록**(dev·prod 각각, 최초 1회): 아래 "Crashlytics 알림". 등록하지 않고 배포하면 CLI가 값을 묻거나 실패한다
- **`syncHolidays` 첫 배포 직후 1회 수동 실행**: 스케줄 첫 실행이 다음 날 새벽이므로 Cloud Scheduler 콘솔에서 `syncHolidays` 작업을 "강제 실행"한다
- **과거 공휴일 채우기**(dev·prod 각각, 최초 1회): 아래 "과거 공휴일 채우기"

## 과거 공휴일 채우기

`syncHolidays`는 작년부터만 받으므로 2004년\~작년은 스크립트로 한 번 채운다 (ADR-0002). `holidays/{year}` 문서가 이미 있는 연도는 건드리지 않는다.

1. 처음 한 번 `gcloud auth application-default login`으로 로그인한다
2. `functions/`에서 받은 공휴일을 확인한다. 아무것도 저장하지 않는다. 인증키는 화면에 나오지 않게 환경 변수로 바로 넘긴다

   ```bash
   DATA_GO_KR_SERVICE_KEY=$(firebase functions:secrets:access DATA_GO_KR_SERVICE_KEY -P dev) \
     npm run backfill-holidays -- --project studio-chance
   ```

3. 맞으면 `--execute`를 붙여 다시 실행한다. prod는 `-P prod`와 `--project studio-chance-prod`로 바꾼다

- `받지 못함`으로 끝난 연도는 다시 실행하면 그 연도만 조회한다
- `공휴일이 없는 응답`은 저장하지 않는다. 앱은 그 연도를 요일 색으로만 보여준다
- API에서 빠진 공휴일도 있다(2012년 전의 선거일, 2015-08-14 임시공휴일). 채우지 않고 받은 그대로 둔다 (#142)

## Analytics 데이터 삭제

사용 데이터 수집 동의를 철회하거나 계정을 삭제하면 `deleteAnalyticsData`가 Google Analytics에 데이터 삭제를 요청한다 (ADR-0010).

준비 (dev·prod 각각, 최초 1회):

1. Google Analytics Admin API를 켠다: `gcloud services enable analyticsadmin.googleapis.com --project studio-chance`
2. Google Analytics → 관리 → 속성 액세스 관리에서 함수의 실행 계정을 **편집자**로 추가한다.
   실행 계정은 `<프로젝트 번호>-compute@developer.gserviceaccount.com`이다 (dev는 `908483688842`)

- 함수가 재시도(`retry: true`)를 켜서 처음 배포할 때 CLI가 `--force`를 요구한다. 재시도해도 결과가 같은 함수라 붙여도 된다
- **확인**: 개인정보 설정에서 사용 데이터 수집을 켰다가 끄고 `firebase functions:log --only deleteAnalyticsData -P dev`에 `Analytics 데이터 삭제 요청 완료`가 남는지 본다.
  `403`이면 위 준비가 빠진 것이다
- **요청이 계속 실패하면** 24시간쯤 재시도하다 멈추고, 지우지 못한 앱 설치 ID는 오류 로그의 `appInstanceId`에만 남는다. 원인을 고친 뒤 그 ID로 직접 요청한다
  ([submitUserDeletion](https://developers.google.com/analytics/devguides/config/admin/v1/rest/v1alpha/properties/submitUserDeletion)의 "Try it!")

## Crashlytics 알림

`functions/src/crashlytics/`의 함수들이 새로운 심각한 문제, 새로운 심각하지 않은 문제, 새로운 ANR, 발생 빈도가 높아진 문제, 회귀된 문제를 Discord 채널에 알린다.
이미 알린 문제는 닫은 뒤 다시 발생하거나(회귀) 빈도가 높아질 때만 또 알린다. dSYM 누락은 함수로 받을 수 없어 콘솔의 알림 설정에서 이메일로 받는다.

- **준비**(dev·prod 각각, 최초 1회): 알림을 받을 채널에서 웹훅을 만들고 주소를 `firebase functions:secrets:set DISCORD_WEBHOOK_URL -P dev`에 붙여 넣는다.
  주소를 아는 사람은 누구나 채널에 글을 쓸 수 있으므로 저장소나 이슈에 적지 않는다
- 채널을 옮기거나 주소가 새어 나갔으면 새 웹훅으로 같은 명령을 실행하고 함수들을 다시 배포한다. 예전 웹훅은 Discord에서 지운다
- 예외 메시지는 사용자 정보가 섞일 수 있어 보내지 않는다. 알림의 링크로 콘솔을 열어 본다
- **알림이 오지 않으면** `firebase functions:log --only notifyNewNonfatalIssue -P dev`를 본다. `Discord HTTP 404`면 웹훅이 지워진 것이다

## 문의한 사용자의 충돌 기록 찾기

문의 메일의 '기기 ID'는 FID이고, 앱이 켜질 때 Crashlytics에 커스텀 키 `fid`와 사용자 ID로 붙인다.

- Firebase 콘솔 → Crashlytics에서 커스텀 키 `fid`가 메일의 값과 같은 이슈를 검색한다. 이슈 안에서는 이벤트를 같은 키로 거른다
- 앱을 다시 설치하면 FID가 바뀌므로 그 전의 기록은 나오지 않는다
- **지워 달라고 하면** [삭제 API](https://firebase.google.com/docs/reference/crashlytics/rest/v1alpha/projects.apps.users/deleteCrashReports)의 사용자 ID에 FID를 넣어 부른다. iOS 앱과 Android 앱을 따로 불러야 하고, 프로젝트에서 Firebase Crashlytics API(`firebasecrashlytics.googleapis.com`)를 먼저 켜야 한다. v1alpha이고 아직 써 보지 않았다

## 출시 빌드 확인

PR CI의 앱 빌드(`ios.yml`·`android.yml`)는 dev debug라 릴리스에서만 나는 실패(Dart AOT 컴파일, Swift 최적화·R8, prod 빌드 설정)를 거르지 못한다.
`release.yml`이 iOS(서명 없이)와 Android(App Bundle) prod 릴리스 빌드를 해서 이것을 본다.

- `main`에 푸시되면 자동으로 돈다. `develop`을 PR 없이 머지하므로 결과는 머지 뒤에 나온다. 실패하면 `develop`에서 고쳐 다시 머지한다
- 머지 전에 보려면 Actions 탭 → Release → Run workflow에서 `develop`을 골라 돌린다 (`gh workflow run release.yml --ref develop`)
- 서명·App Attest·Play Integrity·실제 푸시는 이 빌드로 알 수 없다. TestFlight와 Play 내부 테스트에서 확인한다
- Android 릴리스 빌드는 CI일 때 Crashlytics 매핑 파일 업로드를 끈다(`android/app/build.gradle.kts`). 로컬 릴리스 빌드는 그대로 올린다

## TTL·cascade 동작 확인 (dev)

TTL과 `cascadeStoreDelete`는 에뮬레이터에서 돌릴 수 없어 dev에서 확인한다. TTL 정책은 켠 뒤 활성화까지 시간이 걸리고, 만료 문서는 만료 후 최대 24시간 안에 지워진다.

1. `firebase deploy --only functions -P dev` → `firebase deploy --only firestore:indexes -P dev` (순서를 바꾸면 그 사이 지워진 점포의 예약이 고아가 된다)
   - `cascadeStoreDelete`는 재시도(`retry: true`)를 켜서 처음 배포할 때 CLI가 `--force`를 요구한다. 재시도해도 결과가 같은 함수라 붙여도 된다
2. TTL 정책과 `reservations.writerId` 인덱스가 `CREATING`에서 벗어났는지 본다 (첫 배포 후 수십 분 걸릴 수 있다)
   - `gcloud firestore fields ttls list --project studio-chance` (prod는 `studio-chance-prod`)
   - `gcloud firestore indexes fields describe writerId --collection-group=reservations --project studio-chance`
   - 인덱스가 준비되기 전에 `purgeDeletedUsers`를 실행하면 `FAILED_PRECONDITION: ... index is not ready yet`으로 실패한다
   - **TTL 정책이 처음 켜질 때 이미 만료돼 있던 점포는 `cascadeStoreDelete` 없이 지워진다.** dev에서 정책이 ACTIVE가 되는 순간
     만료된 점포가 일괄 삭제됐지만 트리거가 호출되지 않아 예약이 고아로 남았다(2026-10-27). 정책을 켜기 전에 `expiresAt`이 지난
     점포가 있는지 보고, 있으면 먼저 콘솔에서 점포 문서를 지워 cascade를 돌린다
3. 테스트 문서는 정책이 ACTIVE가 된 **뒤에** 넣는다 (위 이유로 그 전에 넣은 문서는 cascade 확인에 쓸 수 없다)
   - `stores/ttl-test`: `deletedAt`·`expiresAt`을 과거 시각으로, 하위에 `reservations/r1`·`r2`.
     `memberById`에 `ttl-user: {role: 'STAFF'}`를 넣고 `users/ttl-user/storeInfos/ttl-test` 문서와 빈 문서 `storeIds/ttl-test`를 둔다
   - `inviteLookupAttempts/ttl-test`: `count: 1`, `windowStartAt`·`expiresAt`을 과거 시각으로
4. 24시간 안에 점포·예약 2건·시도 문서와 `users/ttl-user/storeInfos/ttl-test`, `storeIds/ttl-test`가 모두 사라졌는지 본다. 점포만 사라지고 예약이나 점포 항목, 표식(`storeIds`)이 남으면 `cascadeStoreDelete` 로그를 본다
5. `purgeDeletedUsers`는 Cloud Scheduler 콘솔에서 "강제 실행"(또는 `gcloud scheduler jobs run firebase-schedule-purgeDeletedUsers-asia-northeast3 --location asia-northeast3 --project studio-chance`)해 확인한다. `users/purge-test`에 `{nickname, deletedAt}`만 넣되 `deletedAt`을 8일 이상 전으로 두고 실행하면 지워지고,
   `writerId: 'purge-test'`인 예약이 어느 점포에든 있으면 남아야 한다
   - 가입을 마치지 않은 계정도 함께 지운다. 만든 지 30일이 지난 계정만 대상이라 바로 확인하려면 로그의 `가입을 마치지 않았거나 삭제 뒤에 남은 계정 정리 완료`와 지운 수를 본다.
     `auth/insufficient-permission`으로 실패하면 함수를 실행하는 서비스 계정에 Firebase Authentication 관리자 권한이 없는 것이다

## App Check 디버그 토큰 등록 (dev 기기)

초대 코드 Callable(`lookupInviteCode`·`issueInviteCode`·`getServerTime`)은 App Check를 강제한다. dev 기기(실기기·시뮬레이터·에뮬레이터)에서 디버그 토큰을 등록하지 않으면
초대 코드 조회·발급이 전부 "권한이 없습니다"로 떨어진다(`mapFirebaseCode`가 `unauthenticated` → `StorePermissionDeniedException`).
`getServerTime`은 실패해도 화면에 드러나지 않고 남은 시간이 기기 시계로 표시될 뿐이다.
OCR(스크린샷으로 자동 입력)도 App Check 토큰을 받지 못해 "일시적인 에러가 발생했습니다"로 실패한다.
dev 플레이버는 시작할 때 토큰을 받아 보고, 실패하면 `flutter run` 출력에 이 절을 가리키는 경고를 남긴다(`main_dev.dart`).
prod는 Play Integrity / App Attest를 쓰므로 이 절차가 필요 없다.

Callable 3개는 코드(`enforceAppCheck: true`)가 강제하고, 나머지는 Firebase 콘솔의 App Check 설정이 강제한다. 콘솔 강제 범위는 프로젝트마다 다르다.

| 프로젝트 | 콘솔에서 App Check를 강제하는 서비스 |
| :-- | :-- |
| dev (`studio-chance`) | AI Logic |
| prod (`studio-chance-prod`) | Firestore, AI Logic, Authentication, Google Identity for iOS |

dev에서 토큰이 없어도 로그인·Firestore가 동작하는 것은 이 차이 때문이다. prod에서는 App Attest·Play Integrity 증명이 실패하면 로그인과 Firestore 요청도 거부된다.

1. **원인 확인**: 화면에는 원인이 드러나지 않으므로 로그로 판별한다.
   - 초대 코드: `firebase functions:log --only lookupInviteCode -P dev`에 `{"verifications":{"auth":"VALID","app":"INVALID"}}`가 찍히면 이 경우다
   - OCR: 앱 로그의 `OCR 분석 실패`에 `exchangeDebugToken`·`403`·`App attestation failed`가 찍히면 이 경우다
2. **토큰 찾기**: 토큰은 **기기·앱 설치 단위**라 기기를 바꾸거나 앱을 재설치하면 새로 발급된다 (`main_dev.dart`는 Android·Apple **양쪽** 디버그 Provider를 켠다)
   - Android: 앱 시작 시 logcat의 `DebugAppCheckProvider`에 출력
   - iOS: 시스템 로그에 `Firebase App Check debug token:`으로 출력된다. Firebase Apple SDK 13에서는 `-FIRDebugEnabled` 없이도 찍히지만 `flutter run` 출력에는 나오지 않는다.
     시뮬레이터는 `xcrun simctl spawn <UDID> log show --last 10m --predicate 'eventMessage CONTAINS "App Check debug token"'`, 실기기는 Xcode 콘솔이나 Console.app에서 본다
3. **등록**: Android 앱과 iOS 앱은 **각각 따로** 등록해야 한다. 이름은 기존 항목처럼 `<OS 버전> - <기기>`(예: `iOS 27.3 - iPhone Air`)로 붙인다
   - CLI: `firebase appcheck:debugtokens:create <토큰> --app <앱 ID> --display-name "<이름>" -P dev`.
     iOS는 SDK가 토큰과 앱 ID를 채운 이 명령을 로그에 함께 찍어 준다. 앱 ID는 `firebase apps:list -P dev`로도 본다
   - 콘솔: **Security > App Check > Apps** 탭에서 해당 앱의 ⋮ 메뉴 → **Manage debug tokens**
   - 등록된 토큰은 `firebase appcheck:debugtokens:list --app <앱 ID> -P dev`로 보고, 더 쓰지 않는 기기의 토큰은 `firebase appcheck:debugtokens:delete <토큰 ID> --app <앱 ID> -P dev`로 지운다

## Sign in with Apple 설정 (dev·prod)

Apple 로그인은 Apple이 준 idToken만 검증하므로 아래 설정이 틀려도 성공한다. 틀린 설정은 계정 삭제와 Apple 연동 해제의 Apple revoke에서야 드러난다.
계정 삭제는 revoke가 실패해도 계속되므로(#31) 화면에는 아무것도 보이지 않는다. 연동 해제는 '서버 에러가 발생했습니다'라고 알리고 멈추므로, 설정을 고칠 때까지 Apple 연동을 해제할 수 없다.

- **증상**: 계정 삭제나 Apple 연동 해제 로그에 `Apple revoke 실패`가 찍히고 예외가 `invalid-credential`, 메시지가 `HttpMetadata{status=400, ...}`다.
  Apple ID 이메일로 연결 해제 메일이 오지 않는다
- **Apple Developer > Identifiers**: primary App ID `com.snmac.studio-chance`의 Sign in with Apple 그룹에 아래가 모두 있어야 한다
  - dev App ID `com.snmac.studio-chance.dev`
  - Services ID `com.snmac.studio-chance.signin`(prod)·`com.snmac.studio-chance.dev.signin`(dev). 각 Services ID의 도메인은 `<Firebase 프로젝트 ID>.firebaseapp.com`,
    Return URL은 Firebase 콘솔 Apple 제공자 창에 나오는 콜백 URL
- **Firebase 콘솔 > Authentication > 로그인 방법 > Apple** (dev·prod 각각)
  - 서비스 ID: 위 Services ID
  - OAuth 코드 흐름 구성: 팀 ID `NCJMGH8Z64`, 키 ID·비공개 키는 **Apple Developer > Keys에 실제로 있는** Sign in with Apple 키.
    키는 primary App ID 그룹 단위라 dev·prod가 같은 키를 써도 된다
  - 콘솔은 저장한 비공개 키를 다시 보여주지 않는다. 키 ID가 Keys 목록에 있는지로 확인한다
  - 2026-10-29 dev에는 Keys에 없는 키가 들어 있어 revoke가 모두 실패했다(#48)
- **확인**: 계정을 삭제한 뒤 연결 해제 메일이 오면 revoke된 것이다. 시뮬레이터의 Apple 시트는 해제 뒤에도 동의 화면 없이
  바로 '로그인'으로 나올 수 있어 판단 근거가 되지 않는다

## iOS 포그라운드 알림 표시 확인

iOS에서 포그라운드 알림이 보이지 않으면 `setForegroundNotificationPresentationOptions` 설정을 의심한다(이유는 `NotificationController` 주석).

- 시뮬레이터 로그로 확인: 꺼진 상태 `Received response 0` / `shouldPresentAlert: 0`, 켜진 상태 `Received response 7` / `shouldPresentAlert: YES`
- 시뮬레이터에 푸시 보내기: `xcrun simctl push <device> <bundleId> payload.apns`
  (APNs·FCM을 우회하므로 전달 경로가 아닌 **표시·탭 처리만** 검증된다)

## 의존성 점검

deprecation과 낡은 의존성은 아무도 보지 않으면 쌓인다. Dependabot이 PR을 열고, Dependabot이 다루지 않는 것은 분기마다 손으로 본다.

### Dependabot (`.github/dependabot.yml`)

- **버전 업데이트**: 분기 1회. patch는 PR을 만들지 않고, 서로 맞물리는 패키지(FlutterFire, 코드 생성 스택, Firebase 서버·테스트 SDK)는 한 PR로 묶인다
- **보안 업데이트**: 주기와 무관하게 취약점 경보가 뜨면 바로 PR이 열린다. 저장소 Settings의 Dependabot alerts·security updates로 켜 둔다
  - `dependabot.yml`의 ignore는 모두 `update-types`로 써서 보안 업데이트를 막지 않는다. 보안 업데이트에는 ignore의 `versions`만 적용되기 때문이다(GitHub 문서에는 명시가 없고 dependabot-core 구현 기준). ignore를 추가할 때도 `versions` 대신 `update-types`를 쓴다
- Dependabot PR은 이슈 없이 열리므로 커밋·PR 제목 컨벤션의 예외다

### Dependabot PR 처리

- `deprecated_member_use`가 warning이라 업그레이드가 새 deprecation을 끌고 오면 CI가 실패한다. 그 PR 브랜치에서 고쳐서 머지한다
- **pub — 앱 빌드는 `ios.yml`(macOS)과 `android.yml`이 한다.** Dependabot은 Package.resolved를 갱신하지 않아, 네이티브 플러그인(FlutterFire, google_sign_in 등)이 바뀐 PR은
  "빌드가 Package.resolved를 바꿨다"로 실패한다. PR 브랜치에서 `fvm flutter build ios --simulator --flavor dev --target lib/main_dev.dart`를 돌려
  바뀐 `ios/Runner.xcworkspace/.../Package.resolved`를 `ios/Runner.xcodeproj/.../Package.resolved`에도 복사해 함께 커밋한다
- **pub — 코드 생성 스택(`codegen` 그룹)**: Dependabot은 생성 파일을 다시 만들지 않는다.
  PR 브랜치에서 `fvm dart run build_runner build --delete-conflicting-outputs`를 돌려 생성 파일 변경을 커밋한다
- **npm**: `cd functions && npm test` 후 `firebase deploy --only functions -P dev`로 배포 로그에 경고가 없는지 본다. prod는 머지 후 배포한다

### 분기마다 손으로 볼 것

정식 출시 직전에도 한 번 본다.

- **Dependabot이 올리지 않는 버전**
  - Flutter SDK: `.fvmrc`(`fvm use <버전>`으로 바꾼다. CI도 이 파일을 읽는다), `pubspec.yaml`의 `environment.sdk`
  - Node 런타임: `functions/package.json`의 `engines.node`, CI의 `node-version`, `@types/node`(메이저를 런타임에 맞춘다).
    Cloud Functions 런타임 지원 일정은 `firebase-tools`의 `lib/deploy/functions/runtimes/supported/types.js`에 있다
- **`dependabot.yml`에서 임시로 막아 둔 항목**: 주석에 적힌 이슈가 해결됐으면 ignore를 지운다
- **문의 메일 정리**: `space_manager@icloud.com`에서 받은 지 9개월이 지난 문의와 그 답장, 보낸 지 9개월이 지난 안내 메일을 지우고 휴지통도 비운다. 처리방침에서 1년만 보관한다고 약속했고, 다음 점검이 3개월 뒤라 9개월을 기준으로 한다
- **OCR 모델의 지원 종료일**: 아래 "OCR 모델 변경"의 확인처에서 본다. 종료일이 다가오면 모델을 바꾼다
- **현황 실측**

  ```bash
  fvm dart analyze             # deprecated_member_use는 warning으로 나온다
  fvm dart fix --dry-run
  fvm flutter pub outdated
  cd functions
  npm outdated
  npm audit --omit=dev         # 운영 의존성. dev 도구(firebase-tools 등)의 경보는 상류 수정을 기다리는 경우가 많다
  ```

## OCR 모델 변경

예약 스크린샷 OCR이 쓰는 Gemini 모델은 Remote Config의 `ocr_model_name`으로 정한다. 앱 업데이트 없이 바꿀 수 있다.
콘솔 값이 비어 있거나 아직 가져오지 못했으면 앱 기본값(`lib/data/data_sources/remote_config.dart`의 `defaultOcrModelName`)을 쓴다.

- **모델 목록과 지원 종료일**: Firebase AI Logic의 [지원 모델](https://firebase.google.com/docs/ai-logic/models),
  모델별 종료일은 Agent Platform(구 Vertex AI) 모델 문서. 앱은 `FirebaseAI.agentPlatform()`(location `global`)을 쓰므로 그쪽 종료일이 기준이다
- **반영 시간**: 앱을 **처음부터 다시 실행할 때(콜드 스타트)만** 가져와 바로 적용한다. 백그라운드에서 돌아올 때는 가져오지 않는다.
  다시 실행해도 직전에 가져온 지 최소 간격(dev 5분 / prod 24시간)이 지나지 않았으면 캐시를 쓴다.
  그래서 prod는 바꾼 뒤 "24시간이 지나고 앱을 다시 실행한 기기"부터 반영된다. 앱을 오래 켜 둔 기기는 더 늦으므로
  모델 지원 종료일보다 **며칠 이상 앞서** 바꾼다
- **잘못된 모델 ID를 넣으면 OCR이 전부 실패한다.** 기본값으로 되돌리는 폴백이 없다(설정 오류를 가리지 않기 위해). 개발 빌드는 로그에 `Gemini 호출 실패 - 모델: ...`이 찍히고, 사용자 기기의 실패는 Crashlytics에 `스크린샷 자동 입력 실패`로 남는다. 그때 쓴 모델은 커스텀 키 `ocr_model_name`에 있다

### 바꾸는 순서

1. **dev**(`studio-chance`) 콘솔 Remote Config에서 `ocr_model_name`을 바꿔 게시한다
2. dev 앱을 다시 실행하고 로그의 `Remote Config 적용 - ocr_model_name: ...`으로 새 값을 확인한다 (예전 값이면 5분 뒤 다시 실행)
3. `개발 자료/OCR 예제`의 4장을 돌려 이전 모델과 비교한다
   - 예약자명·연락처·입퇴실 시각·인원·플랫폼이 맞는지
   - memo에 입실·퇴실 안내문이 들어가지 않는지 (프롬프트 규칙 7. 모델에 따라 지키지 않는 경우가 있었다)
   - 응답 시간
4. 문제가 없으면 **prod**(`studio-chance-prod`)에 같은 값을 게시한다
5. 앱 기본값(`defaultOcrModelName`)도 다음 앱 업데이트 때 같은 값으로 맞춘다. 새로 설치한 앱의 첫 OCR은 기본값을 쓰기 때문이다
