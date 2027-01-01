# 마이페이지 / 하단 탭바

마이페이지와 그 아래 화면(계정·계정 삭제·개인정보 설정·점포 상세·멤버·위임·내 설정·승인 대기 모달·점포 수정), 하단 탭바를 고칠 때 읽는다.

- 하단 탭바의 세 탭(홈·예약 통계·마이페이지)은 `tabsRoute`로 묶는다. 한 번 연 탭은 다른 탭으로 옮겨도 남아 있다가 로그아웃하거나 앱을 끄면 없어진다. 그래서 탭 화면에서는 다음을 지킨다
  - `initState`는 처음 열 때 한 번만 불린다. 다시 들어올 때 새로 불러올 Provider는 `TabLeaveMixin.onTabLeft`에서 무효화한다
  - 숨은 탭도 autoDispose Provider를 붙잡는다. 다른 탭에서도 쓰는 Provider(`storeDetailProvider` 등)는 `TabScope.isActiveOf`가 true일 때만 watch한다. 그러지 않으면 다른 탭이 예전 값을 계속 보여준다
  - 숨은 탭에서도 `ref.watch`는 멈추지만 `ref.listen`은 계속 듣는다. 처리하던 일의 실패는 그대로 알리고(확인 창은 보고 있는 탭 위에 뜬다), 그 탭에서만 뜻이 있거나 다른 탭도 알리는 것은 `TabScope.isActiveOf`로 막는다
  - 불러오기를 기다렸다가 다음 화면이나 모달을 열 때는 `mounted`와 함께 `context.isInVisibleTab`을 본다
- 예약 모달을 연 채 알림을 누르면 모달은 입력한 내용과 함께 홈 탭에 남는다
  - 모달의 안내는 `showCustomAlertDialog(waitsForTab: true)`로 홈에 돌아왔을 때 띄운다
  - 모달 위에 여는 화면(입금·확정 안내문 등)은 `parentNavigatorKey`로 탭 바깥에 연다. 탭 안에 남으면 옮겨 간 탭에서 Android 뒤로 가기가 듣지 않는다
- `/my-page` 하위는 온보딩과 동일한 `_roleSubRoutes()`를 재사용한다 — 점포 추가 플로우를 중복 구현하지 않는다.
- 점포별 기능은 마이페이지 점포 행을 탭해 여는 점포 상세(`storeDetailLocation(storeId)`)에 있다. 구성은 내 역할과 삭제 예정 여부에 따라 다르다 (`StoreDetailScreen` 주석). 승인 대기 점포는 상세가 없고 행의 '신청 취소'만 동작한다.
- 점포 삭제는 삭제 예정 점포로 만든다 (ADR-0007). 7일 동안 읽기 전용으로 남고 관리자가 점포 복구·영구 삭제를 한다. 예약을 쓸 수 있는지는 `UserStoreInfo.canWriteReservations`로 본다
- 닉네임 변경·소셜 로그인 연동·로그아웃·계정 삭제는 프로필 행을 탭해 여는 계정 화면(`AccountScreen`)에 있다.
- 소셜 로그인 연동(해제 포함)
  - 이메일이 달라도 연동할 수 있고 uid는 바뀌지 않는다. 콘솔의 "동일한 이메일을 사용하는 계정 연결"은 로그인할 때의 동작만 정한다
  - 이미 다른 계정으로 가입된 소셜 계정은 연동할 수 없다(`credential-already-in-use`). 아무 데도 연동되지 않은 소셜 계정이라도 이메일이 다른 계정과 같으면 연동할 수 없다(`email-already-in-use`). 두 계정의 데이터는 합치지 않는다
  - 해제는 **남는 계정으로 인증한 뒤에만** 한다. 지금 로그인에 쓴 계정도 해제할 수 있어, 확인하지 않으면 다음부터 로그인하지 못할 수 있다. Firebase는 마지막 하나의 해제도 막지 않으므로 `AuthUseCase.unlinkProvider`가 서버의 최신 상태로 막는다
  - **가입할 때 쓴 소셜 계정은 해제할 수 없다.** 해제해도 Firebase 계정의 이메일은 가입할 때 것으로 남는다. 그래서 마이페이지에 해제한 계정의 이메일이 계속 보이고, 그 계정으로 다시 로그인하면 `@gmail.com`은 원래 계정에 다시 연동되고 회사·학교 메일은 로그인이 거부된다 (Auth 에뮬레이터로 확인)
    - 가입 수단은 계정을 만들 때 `private/account`의 `signUpProvider`에 한 번만 저장한다. 나중에는 알아낼 방법이 없다
    - 가입 수단을 모르거나(필드 추가 전에 만든 계정 등) 이미 연동이 풀렸으면 마지막 하나만 막는다
  - 해제한 계정으로 다시 로그인하면 이메일이 다를 때는 새 계정이 생긴다. 이메일이 같으면 콘솔 설정상 같은 이메일의 계정을 둘 만들 수 없다. Google(`@gmail.com`)은 원래 계정에 자동으로 다시 연동되는 것을 dev에서 확인했다. Apple은 확인하지 않았고, 로그인이 거부될 수도 있다
  - 연동 상태는 `linkedProvidersProvider`(Firebase Auth의 `providerData`)로 본다. Firestore의 `authProviders`는 로그인할 때만 갱신된다
- 하단 메뉴는 `AppInfoSection`이다. '리뷰 및 별점 주기'는 스토어 주소가 생길 때까지 준비 중이라고만 알린다 (#123). '문의하기' 메일은 로그인 실패 안내 창과 같은 `openSupportEmail`로 연다
- 개인정보 처리방침과 이용약관은 하단 메뉴, 로그인 화면, 가입 동의 화면에서 연다. 웹 문서라 `openLink`가 앱 위에 인앱 브라우저로 띄운다
- 스크린샷 전송·사용 데이터 수집 동의는 하단 메뉴에서 여는 개인정보 설정(`PrivacySettingsScreen`)에서 바꾼다 (ADR-0010)
  - 다른 기기에서 바꾼 동의는 `ConsentSyncController`가 받아 사용자 정보를 다시 읽는다. 화면에서 따로 새로 고치지 않는다
  - 처음 묻는 곳은 따로 있다. 스크린샷 전송은 예약 모달의 '스크린샷으로 자동 입력'(`ensureScreenshotConsent`), 사용 데이터 수집은 가입 첫 화면(`OnboardingConsentScreen`)이다
  - 자세한 안내문은 `consent_notice.dart` 한 곳에 있고, 동의를 묻는 화면과 개인정보 설정의 '자세히 보기'가 함께 쓴다. 개인정보 처리방침과 같은 내용이어야 하며 `consent_notice_test.dart`가 비교한다
  - 보내는 정보·받는 곳·목적이 바뀌면 안내문과 그 짧은 설명(`summary`, 스위치·체크 항목 아래에 보인다)을 함께 고치고 `ConsentType.noticeVersion`을 올린다
- 폰트를 추가하면 라이선스 원문을 `assets/licenses/`에 넣고 `registerFontLicenses`에 등록한다. Flutter는 패키지의 라이선스만 자동으로 모은다
- 마이페이지 아래 화면(계정·계정 삭제·개인정보 설정·점포 상세·멤버·위임·내 설정·승인 대기 모달)은 실패를 스스로 알리지 않는다. 뒤에 깔린 `MyPageScreen`이 한 번만 알린다 — 아래 화면도 들으면 다이얼로그가 두 번 뜬다 (그 리스너 주석)
- 승인 대기 멤버 관리는 `showPendingMemberModal(context, storeId)` 모달이며, 점포 상세의 '승인 대기' 행과 가입 신청 알림 딥링크 두 곳에서 같은 모달을 연다.
  - 승인·거절은 신청자마다 따로 처리한다 (`pendingMemberControllerProvider(storeId, uid)`). 처리 중인 행만 버튼 자리에 로딩 인디케이터를 보여주고, 다른 행은 그대로 누를 수 있다
  - 실패는 `pendingMemberFailureProvider`로 모아 `MyPageScreen`이 알린다. 신청자별 컨트롤러는 한꺼번에 들을 수 없다
- 점포 수정은 최상위 `/store-edit` 라우트(`pushStoreEdit`)다. 점포 상세의 '점포 정보 수정' 행과 예약 계산 내역 시트의 '요금 설정' 버튼이 `StoreEditLauncher` mixin으로 연다. 시트에서 열 때는 예약 모달을 닫지 않고 그 위에 쌓는다.
- 점포 색상·점포 메모는 멤버마다 따로 두는 값이라 점포 상세 '내 설정'에서 고친다. 점포 수정 폼에는 없고 생성 폼에만 있다.
- 승인 시 역할은 **신청자가 초대 코드 단계에서 고른 값을 그대로** 쓴다. 관리자는 승인 후 멤버 화면(`StoreMemberScreen`, 점포 상세의 멤버 행에서 연다)에서 역할을 바꾼다.
