// 글자 배율
/// 기기 글자 크기 설정을 따를 때 허용하는 최대 배율 (#58).
///
/// Android 130%까지는 그대로 따르고, iOS는 일반 크기 최대(xxxL ≈ 1.35)에서 살짝
/// 깎인다. 그 위의 손쉬운 사용 크기는 막는다. 크기가 디자인상 고정된 위젯은 이 값과
/// 별개로 위젯 범위에서 배율을 고정한다 — 전역을 다시 고정하지 않는다.
const double maxTextScaleFactor = 1.3;

const double inputFormComponentHeight = 48.0;

/// 메모 필드 최소 높이 (MemoTextField minLines=3 + 패딩 기준)
const double memoMinHeight = 96.0;
const double verticalPadding = 32.0;
const double horizontalPadding = 16.0;
const double formBorderRadius = 12.0;

/// 입력 폼 행(TitleNavigationButton·TitleTextLabel)에서 제목이 쓸 수 있는 최대 폭
/// 비율. 제목은 필요한 만큼만 쓰고 나머지는 내용이 쓴다.
const double formRowTitleMaxWidthFraction = 2 / 3;

/// 입력 폼 행에서 내용이 길어도 제목에 붙지 않도록 두는 최소 간격.
const double formRowTitleContentGap = 8.0;

// 모달
const double modalTopCornerRadius = 10.0;

// 홈 화면 - 네비게이션 바
const double homeNavBarHeight = 44.0;

// 홈 화면 - 캘린더
const double timeColumnWidth = 44.0;
const double allDayRowHeight = 40.0;

/// 종일 행 접기/펼치기 토글 아이콘 크기.
const double allDayToggleIconSize = 14.0;

/// 종일 행 접기/펼치기 토글의 터치 영역 높이 (행 높이에서 상단 여백 제외).
const double allDayToggleHitHeight = allDayRowHeight - 2;

/// 종일 행 접기/펼치기 전환 시간.
const Duration allDayExpandDuration = Duration(milliseconds: 200);

/// 종일 행을 펼쳤을 때 세로로 쌓을 수 있는 최대 칸 수.
/// 초과분은 마지막 칸의 "+N건 더보기" 행으로 접힌다.
const int allDayMaxStackCount = 3;

/// "+N건 더보기" 행 높이. 행 전체가 터치 영역이라 글자 높이만큼 줄이지 않는다.
const double allDayMoreRowHeight = 24.0;
const double allDayOverflowBadgeHeight = 14.0;

/// 종일 셀 초과 배지가 차지하는 가로 공간 — ReservationCell 콘텐츠가 배지와
/// 겹치지 않도록 이 만큼 우측 여백을 추가로 확보한다.
const double allDayOverflowBadgeReservedWidth = 24.0;
const double defaultHourHeight = 40.0;
const double minHourHeight = 36.0;
const double maxHourHeight = 72.0;
const double calendarDividerThickness = 0.5;
const double currentTimeLineThickness = 1.0;
const double currentTimeCapsuleWidth = 32.0;
const double currentTimeCapsuleHeight = 13.0;

// 홈 화면 - 월간 캘린더
const double monthlyCalendarDayRowHeight = 40.0; // 날짜 셀 행 높이
const double monthlyCalendarWeekdayRowHeight = 20.0; // 요일 헤더 행 높이
const double monthlyCalendarDotSize = 5.0; // 예약 점 지름
const int monthlyCalendarMaxDotCount = 3; // 날짜 칸 하나에 그리는 예약 점 수
const double monthlyCalendarHeight =
    260.0; // 5행 기준 높이 (16=패딩 + 20=요일헤더 + 5×44.8=셀)

/// 월간 캘린더 총 높이 (항상 6행 고정)
/// 셀 높이 = (5행 기준 260 - 패딩16 - 요일헤더20) / 5 = 44.8
/// 6행 총 높이 = 16 + 20 + 6 × 44.8 ≈ 304.8
double monthlyCalendarHeightForMonth(DateTime month) {
  const cellHeight =
      (monthlyCalendarHeight - 16.0 - monthlyCalendarWeekdayRowHeight) / 5.0;
  return 16.0 + monthlyCalendarWeekdayRowHeight + 6 * cellHeight;
}

// 홈 화면 - 3일 캘린더 헤더
const double threeDayHeaderHeight = 28.0;

/// 3일 캘린더에서 화면에 동시에 보이는 날짜 열 수.
const int threeDayVisibleColumnCount = 3;

// 홈 화면 - 탭바
const double tabBarHeight = 49.0;
