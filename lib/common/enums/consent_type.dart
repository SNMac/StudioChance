/// 계정에 저장하는 동의 (GLOSSARY.md "이용약관 동의"·"스크린샷 전송 동의"·"사용 데이터 수집 동의")
enum ConsentType {
  /// 필수. `public/terms.html`이 바뀌어 다시 동의받아야 할 때 버전을 올린다 (ADR-0011)
  terms(noticeVersion: 1),
  screenshot(noticeVersion: 1),
  usageData(noticeVersion: 1);

  const ConsentType({required this.noticeVersion});

  /// 지금 보여주는 안내문의 버전. 보내는 정보·받는 곳·목적이 바뀔 때만 올린다 (ADR-0010)
  /// - 올리면 이전 안내문에 한 동의는 모두 동의하지 않은 것이 된다
  final int noticeVersion;

  /// 계정에 남은 동의의 버전([agreedVersion], 기록이 없으면 null)이 지금 안내문에 한 동의인지
  ///
  /// 이용약관은 이 앱보다 새로운 약관에 한 동의도 인정한다. 인정하지 않으면 업데이트하지 않은
  /// 기기가 옛 버전으로 덮어써, 두 기기가 번갈아 계속 다시 묻는다 (ADR-0011)
  bool isCurrentAgreement(int? agreedVersion) =>
      agreedVersion == noticeVersion ||
      (this == terms && agreedVersion != null && agreedVersion > noticeVersion);
}
