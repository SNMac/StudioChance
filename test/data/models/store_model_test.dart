import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_data.dart';

void main() {
  group('StoreModel.toEntity', () {
    test('spaceOptions가 비어있으면 그대로 빈 리스트를 반환한다 (legacy fallback 없음)', () {
      final store = fakeStoreModel.toEntity(
        memberInfos: [],
        waitingMemberInfos: [],
      );

      expect(store.spaceOptions, isEmpty);
    });
  });

  test('안내문에 직접 써넣는 내용은 저장 형식을 거쳐도 그대로 남는다', () {
    final model = fakeStoreModel.copyWith(
      paymentNotes: '입금 기한 안내',
      confirmationNotes: '퇴실 안내',
    );

    final json = model.toEditableJson();
    expect(json['paymentNotes'], '입금 기한 안내');
    expect(json['confirmationNotes'], '퇴실 안내');

    final store = model.toEntity(memberInfos: [], waitingMemberInfos: []);
    expect(store.paymentNotes, '입금 기한 안내');
    expect(store.confirmationNotes, '퇴실 안내');
  });
}
