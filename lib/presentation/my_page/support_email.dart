import 'package:package_info_plus/package_info_plus.dart';

import 'package:studio_chance/constants/app_constants.dart';
import 'package:studio_chance/presentation/providers/app_info_provider.dart';

/// 앱·기기 정보를 본문에 채운 문의 메일 주소(`mailto:`)
Uri supportEmailUri({
  required PackageInfo packageInfo,
  required DeviceSummary device,
}) {
  final body =
      '''
앱 이름: ${packageInfo.appName}
앱 버전: ${packageInfo.version}
앱 빌드: ${packageInfo.buildNumber}
OS 버전: ${device.os}
기기 모델: ${device.model}

점선 아래에 내용을 입력해 주세요. (위 정보가 정확하지 않으면 수정해 주세요.)
--------------------------------------


''';

  // Uri의 queryParameters는 공백을 +로 바꿔 메일 본문에 그대로 보이므로 직접 인코딩한다
  final query = {
    'subject': '${packageInfo.appName} 문의 사항',
    'body': body,
  }.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&');

  return Uri(scheme: 'mailto', path: supportEmail, query: query);
}
