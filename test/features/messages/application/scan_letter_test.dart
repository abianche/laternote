import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/features/messages/application/receive_letter.dart';
import 'package:laternote/features/messages/application/scan_letter.dart';
import 'package:laternote/features/messages/data/letter_codes.dart';
import 'package:laternote/features/messages/data/letters_file.dart';

import '../gift_device.dart';

const id = '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e';

void main() {
  late GiftDevice sender;
  late GiftDevice recipient;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    sender = GiftDevice();
    recipient = GiftDevice();
    recipient.container.listen(scanLetterProvider, (_, _) {});
  });

  ScanLetter scanner() => recipient.container.read(scanLetterProvider.notifier);
  LetterScan scan() => recipient.container.read(scanLetterProvider);

  test('a scanned letter arrives sealed, with its sender', () async {
    await sender.seal(id);
    final codes = await sender.give.codes(id, 'Alessio');

    codes!.forEach(scanner().add);
    await pumpEventQueue();

    expect(scan().done, isTrue);
    final letter = (await recipient.letters()).single;
    expect(letter.id, id);
    expect(letter.sender, 'Alessio');
    expect(letter.openedAt, isNull);
    expect(
      recipient.receiveState.value,
      isA<LetterReceived>()
          .having((r) => r.added, 'added', isTrue)
          .having((r) => r.ready, 'ready', isFalse),
    );
    expect(recipient.notifications.pending.keys, [id]);
  });

  test('scanning the same letter again adds nothing', () async {
    await sender.seal(id);
    final codes = await sender.give.codes(id, 'Alessio');
    codes!.forEach(scanner().add);
    await pumpEventQueue();

    recipient.container.invalidate(scanLetterProvider);
    codes.forEach(scanner().add);
    await pumpEventQueue();

    expect(await recipient.letters(), hasLength(1));
    expect(recipient.receiveState.value?.added, isFalse);
  });

  test('reports progress and codes that are not letters', () async {
    final random = Random(1);
    final codes = splitIntoCodes(
      encodeGift(
        LetterRow(
          id: id,
          body: String.fromCharCodes([
            for (var i = 0; i < 800; i++) 0x4e00 + random.nextInt(0x5000),
          ]),
          scheduledFor: DateTime.utc(2031),
          timezone: 'Europe/Rome',
          createdAt: DateTime.utc(2029),
        ),
        'Alessio',
      ),
    );
    final total = codes.length;
    expect(total, greaterThan(2));

    scanner().add(utf8.encode('https://example.com'));
    expect(scan(), (found: 0, total: 0, unknownCode: true, done: false));

    scanner().add(codes[1]);
    expect(scan(), (found: 1, total: total, unknownCode: false, done: false));

    scanner().add(utf8.encode('https://example.com'));
    expect(scan(), (found: 1, total: total, unknownCode: true, done: false));
    await pumpEventQueue();
    expect(await recipient.letters(), isEmpty);

    codes.forEach(scanner().add);
    expect(scan().done, isTrue);
    await pumpEventQueue();
    expect(await recipient.letters(), hasLength(1));
  });
}
