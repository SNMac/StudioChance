import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_chance/constants/data_constants.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_creation_controller.dart';
import 'package:studio_chance/presentation/commons/store_input/controllers/store_update_controller.dart';

import '../../../../helpers/fake_entities.dart';

void main() {
  late ProviderContainer container;

  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  group('점포명 공백 처리', () {
    test('생성 시 앞뒤 공백을 제거하고 저장한다', () {
      final notifier = container.read(storeCreationControllerProvider.notifier);
      notifier.setName('  스튜디오찬스 1호점 ');
      notifier.setAddress('경기 오산시 경기대로 1');

      expect(notifier.getFormData()?.store.name, '스튜디오찬스 1호점');
    });

    test('수정 시에도 앞뒤 공백을 제거하고 저장한다', () {
      final notifier = container.read(
        storeUpdateControllerProvider(fakeEditableStore).notifier,
      );
      notifier.setName('스튜디오찬스 1호점  ');

      expect(notifier.getFormData()?.store.name, '스튜디오찬스 1호점');
    });

    test('공백만 입력하면 저장할 수 없다', () {
      final notifier = container.read(storeCreationControllerProvider.notifier);
      notifier.setName('   ');
      notifier.setAddress('경기 오산시 경기대로 1');

      expect(container.read(storeCreationControllerProvider).isValid, isFalse);
      expect(notifier.getFormData(), isNull);
    });
  });

  group('나머지 입력의 공백 처리', () {
    late StoreCreationController notifier;

    setUp(() {
      notifier = container.read(storeCreationControllerProvider.notifier)
        ..setName('스튜디오찬스 1호점')
        ..setAddress('경기 오산시 경기대로 1');
    });

    test('공간명의 앞뒤 공백을 제거하고 저장한다', () {
      notifier
        ..setSpaceOptionName(0, ' 1층 홀 ')
        ..addSpaceOption()
        ..setSpaceOptionName(1, '루프탑  ');

      final store = notifier.getFormData()?.store;

      expect(store?.spaceOptions.map((s) => s.name), ['1층 홀', '루프탑']);
    });

    test('주소의 앞뒤 공백을 제거하고 저장한다', () {
      notifier
        ..setAddress(' 경기 오산시 경기대로 1 ')
        ..setAddressDetail(' 2층 201호 ')
        ..setAddressGuide(' 편의점 옆 계단 ');

      final store = notifier.getFormData()?.store;

      expect(store?.address, '경기 오산시 경기대로 1');
      expect(store?.addressDetail, '2층 201호');
      expect(store?.addressGuide, '편의점 옆 계단');
    });

    test('입금 정보의 앞뒤 공백을 제거하고 저장한다', () {
      notifier
        ..setBankName(' 국민은행 ')
        ..setBankAccountNumber(' 1234567890 ')
        ..setBankAccountHolder(' 홍 길동 ');

      final store = notifier.getFormData()?.store;

      expect(store?.bankName, '국민은행');
      expect(store?.bankAccountNumber, '1234567890');
      expect(store?.bankAccountHolder, '홍 길동');
    });

    test('수정할 때 입금 정보를 공백만 남기면 지운다', () {
      final updateNotifier =
          container.read(
              storeUpdateControllerProvider(
                fakeEditableStore.copyWith(
                  bankName: '국민은행',
                  bankAccountNumber: '1234567890',
                  bankAccountHolder: '홍길동',
                ),
              ).notifier,
            )
            ..setBankName(' ')
            ..setBankAccountNumber(' ')
            ..setBankAccountHolder(' ');

      final data = updateNotifier.getFormData();

      expect(data, isNotNull);
      expect(data!.store.bankName, isNull);
      expect(data.store.bankAccountNumber, isNull);
      expect(data.store.bankAccountHolder, isNull);
    });

    test('여러 줄로 쓰는 안내 문구는 쓴 그대로 저장한다', () {
      notifier
        ..setPaymentNotes('\n  입금 기한: 당일\n')
        ..setConfirmationNotes('  주차 1대\n\n');

      final store = notifier.getFormData()?.store;

      expect(store?.paymentNotes, '\n  입금 기한: 당일\n');
      expect(store?.confirmationNotes, '  주차 1대\n\n');
    });

    test('입력하는 동안에는 공백을 지우지 않는다', () {
      notifier
        ..setSpaceOptionName(0, '1층 ')
        ..getFormData();

      final state = container.read(storeCreationControllerProvider);

      expect(state.spaceOptions.first.name, '1층 ');
    });
  });

  group('공간을 복사할 때의 공백 처리', () {
    String copiedNameOf(String name) {
      container.read(storeCreationControllerProvider.notifier)
        ..setSpaceOptionName(0, name)
        ..copySpaceOption(0);
      return container
          .read(storeCreationControllerProvider)
          .spaceOptions[1]
          .name;
    }

    test('앞뒤 공백을 뺀 이름으로 만든다', () {
      expect(copiedNameOf(' 홀 '), '홀 (복사)');
    });

    test('글자 수 제한으로 자른 자리가 공백이어도 공백이 겹치지 않는다', () {
      final kept = '가' * (maxSpaceNameCharCount - ' (복사)'.length - 1);

      expect(copiedNameOf('$kept 나다라마바사'), '$kept (복사)');
    });

    test('이름이 공백뿐이면 비워 둔다', () {
      expect(copiedNameOf('  '), isEmpty);
    });
  });

  group('필수 입력값이 공백뿐이면 저장할 수 없다', () {
    late StoreCreationController notifier;

    setUp(() {
      notifier = container.read(storeCreationControllerProvider.notifier)
        ..setName('스튜디오찬스 1호점')
        ..setAddress('서울시 강남구');
      expect(notifier.getFormData(), isNotNull);
    });

    test('주소와 상세 주소', () {
      notifier
        ..setAddress(' ')
        ..setAddressDetail(' ');

      expect(notifier.getFormData(), isNull);

      // 둘 중 하나만 있으면 된다
      notifier.setAddressDetail('2층');
      expect(notifier.getFormData(), isNotNull);
    });

    test('공간명', () {
      notifier.setSpaceOptionName(0, ' ');

      expect(notifier.getFormData(), isNull);
    });
  });
}
