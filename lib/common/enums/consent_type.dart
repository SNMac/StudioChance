/// 계정에 저장하는 동의 (GLOSSARY.md "스크린샷 전송 동의"·"사용 데이터 수집 동의")
enum ConsentType {
  screenshot(noticeVersion: 1),
  usageData(noticeVersion: 1);

  const ConsentType({required this.noticeVersion});

  /// 지금 보여주는 안내문의 버전. 보내는 정보·받는 곳·목적이 바뀔 때만 올린다 (ADR-0010)
  /// - 올리면 이전 안내문에 한 동의는 모두 동의하지 않은 것이 된다
  final int noticeVersion;
}
