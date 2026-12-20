#!/usr/bin/env bash
# CI에서 gitignore된 Firebase 설정 파일 대신 쓸 스텁을 만든다.
# 분석·테스트·빌드는 파일이 있는지만 보고 값은 쓰지 않는다 (.github/actions/flutter-build-setup)
set -euo pipefail

# 로컬에서 돌리면 gitignore된 진짜 설정 파일을 덮어쓴다. 백업이 없으니 CI에서만 돈다
if [ "${CI:-}" != "true" ]; then
  echo "CI 전용 스크립트다 (CI=true에서만 실행)" >&2
  exit 1
fi

cd "$(dirname "$0")/../.."

DART_STUB='import "package:firebase_core/firebase_core.dart" show FirebaseOptions;
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => throw UnsupportedError("CI stub");
  static const FirebaseOptions android = FirebaseOptions(apiKey:"ci",appId:"ci",messagingSenderId:"ci",projectId:"ci");
  static const FirebaseOptions ios = FirebaseOptions(apiKey:"ci",appId:"ci",messagingSenderId:"ci",projectId:"ci",iosBundleId:"ci");
}'

for flavor in dev prod; do
  echo "$DART_STUB" > "lib/firebase_options_$flavor.dart"

  # Runner 타깃의 빌드 단계가 플레이버에 맞는 파일을 앱에 GoogleService-Info.plist로 복사한다
  cat > "ios/Runner/GoogleService-Info-$flavor.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict/></plist>
PLIST

  # Custom-*.xcconfig가 include한다. Info.plist의 Google 로그인 URL 스킴이 REVERSED_CLIENT_ID를 쓴다
  printf 'API_KEY = ci\nCLIENT_ID = ci\nREVERSED_CLIENT_ID = com.googleusercontent.apps.ci\n' \
    > "ios/GoogleConfig-$flavor.xcconfig"

  # google-services 플러그인이 플레이버의 applicationId와 같은 package_name을 찾는다 (android/app/build.gradle.kts)
  if [ "$flavor" = dev ]; then package=com.snmac.studio_chance.dev; else package=com.snmac.studio_chance; fi
  mkdir -p "android/app/src/$flavor"
  cat > "android/app/src/$flavor/google-services.json" <<JSON
{
  "project_info": {"project_number": "000000000000", "project_id": "ci", "storage_bucket": "ci.appspot.com"},
  "client": [{
    "client_info": {
      "mobilesdk_app_id": "1:000000000000:android:0000000000000000",
      "android_client_info": {"package_name": "$package"}
    },
    "oauth_client": [],
    "api_key": [{"current_key": "ci"}],
    "services": {"appinvite_service": {"other_platform_oauth_client": []}}
  }],
  "configuration_version": "1"
}
JSON
done
