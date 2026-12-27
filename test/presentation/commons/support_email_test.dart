import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:studio_chance/constants/app_constants.dart';
import 'package:studio_chance/presentation/commons/support_email.dart';

void main() {
  test('문의 메일은 지원 주소로 보내고 앱·기기 정보를 본문에 채운다', () {
    final uri = supportEmailUri(
      packageInfo: PackageInfo(
        appName: 'Studio & Chance',
        packageName: 'com.example',
        version: '1.2.3',
        buildNumber: '45',
      ),
      device: (os: 'iOS 27.3', model: 'iPhone Air'),
      installationId: 'fid-123',
    );

    expect(uri.scheme, 'mailto');
    expect(uri.path, supportEmail);
    // 메일 앱은 +를 공백으로 풀지 않는다
    expect(uri.query, isNot(contains('+')));

    // 앱 이름의 &가 항목 구분자로 읽히지 않아야 한다
    final fields = {
      for (final field in uri.query.split('&'))
        field.split('=').first: Uri.decodeComponent(field.split('=').last),
    };
    expect(fields.keys, ['subject', 'body']);
    expect(fields['subject'], 'Studio & Chance 문의 사항');
    for (final value in ['1.2.3', '45', 'iOS 27.3', 'iPhone Air', 'fid-123']) {
      expect(fields['body'], contains(value));
    }
  });
}
