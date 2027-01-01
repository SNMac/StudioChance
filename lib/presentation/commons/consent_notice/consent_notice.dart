/// 동의를 받을 때 보여주는 안내문 (ADR-0010, ADR-0011)
///
/// 개인정보 처리방침(`public/privacy.html`) 3번·7번·9번과 같은 내용이어야 한다. 한쪽을 고치면
/// 다른 쪽도 고친다. 보내는 정보·받는 곳·목적이 바뀌면 `ConsentType`의 버전도 올린다
class ConsentNotice {
  const ConsentNotice({
    required this.title,
    required this.summary,
    required this.items,
  });

  final String title;

  /// 동의 여부를 고르는 스위치·체크 항목 아래에 보여주는 짧은 설명
  final String summary;
  final List<ConsentNoticeItem> items;
}

class ConsentNoticeItem {
  const ConsentNoticeItem(this.title, this.body, {this.contact});

  final String title;
  final String body;

  /// 본문 아래에 링크로 보여주는 연락처
  final ({String label, String url})? contact;
}

const usageDataNotice = ConsentNotice(
  title: '사용 데이터 수집',
  summary: '앱을 개선하기 위해 사용 데이터를 Google(Firebase)로 보냅니다.',
  items: [
    ConsentNoticeItem('목적', '앱이 어떻게 쓰이는지 파악해 개선합니다. 광고에는 쓰지 않습니다.'),
    ConsentNoticeItem(
      '수집하는 항목',
      '앱 설치 ID, Android의 광고 ID, iOS의 기기 식별자(IDFV), 앱을 처음 열거나 다시 연 시각과 '
          '사용 시간, 화면을 연 기록, 앱 업데이트·삭제 기록, 기기 모델, 운영체제와 앱 버전, 언어, '
          'IP 주소로 짐작한 대략적인 위치(국가·도시)',
    ),
    ConsentNoticeItem(
      '보관 기간',
      '앱을 마지막으로 쓴 날부터 최대 14개월. '
          '그 전에 동의를 철회하거나 계정을 삭제하면 지체 없이 Google에 삭제를 요청합니다.',
    ),
    ConsentNoticeItem(
      '받는 곳',
      'Google LLC\n'
          '1600 Amphitheatre Parkway, Mountain View, California 94043, USA',
      contact: (
        label: 'googlekrsupport@google.com',
        url: 'mailto:googlekrsupport@google.com',
      ),
    ),
    ConsentNoticeItem('이전하는 국가', '미국 등 Google이 데이터센터를 운영하는 국가'),
    ConsentNoticeItem('이전하는 시기와 방법', '앱을 쓸 때마다 암호화된 인터넷 통신으로 전송합니다.'),
    ConsentNoticeItem(
      '거부하는 방법',
      '동의하지 않거나 마이페이지의 개인정보 설정에서 철회하면 이전되지 않습니다. '
          '거부해도 모든 기능을 쓸 수 있습니다.',
    ),
  ],
);

const screenshotNotice = ConsentNotice(
  title: '스크린샷 전송',
  summary:
      "'스크린샷으로 자동 입력'을 쓰면 스크린샷(예약자 이름·연락처 포함)과 "
      '내 점포·공간 이름을 Google의 AI(Gemini)로 보내 예약 정보를 입력합니다.',
  items: [
    ConsentNoticeItem('목적', 'Google의 AI(Gemini)가 스크린샷에서 예약 정보를 읽어 입력란을 채웁니다.'),
    ConsentNoticeItem('보내는 항목', '고른 스크린샷(예약자의 이름·연락처와 예약 내용 포함), 내 점포와 공간 이름'),
    ConsentNoticeItem(
      '보관 기간',
      '운영자는 스크린샷을 저장하지 않습니다. '
          'Google은 최대 24시간, 악용이 의심되면 최대 90일 보관합니다.',
    ),
    ConsentNoticeItem(
      '받는 곳',
      'Google Cloud Korea LLC\n'
          '서울 강남구 테헤란로 152\n'
          'Google Asia Pacific Pte. Ltd.와 그 계열사\n'
          '70 Pasir Panjang Road, #03-71, Mapletree Business City II, '
          'Singapore 117371',
      contact: (
        label: 'support.google.com/cloud/contact/dpo',
        url: 'https://support.google.com/cloud/contact/dpo',
      ),
    ),
    ConsentNoticeItem('이전하는 국가', '미국 등 Google Cloud 데이터센터가 있는 국가'),
    ConsentNoticeItem('이전하는 시기와 방법', '스크린샷으로 자동 입력할 때마다 암호화된 인터넷 통신으로 전송합니다.'),
    ConsentNoticeItem(
      '거부하는 방법',
      '동의하지 않거나 마이페이지의 개인정보 설정에서 철회하면 이전되지 않습니다. '
          '거부하면 자동 입력만 쓸 수 없고, 예약을 직접 입력할 수 있습니다.',
    ),
  ],
);
