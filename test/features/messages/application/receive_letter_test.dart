import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/features/messages/application/receive_letter.dart';

import '../gift_device.dart';

const id = '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e';

void main() {
  late GiftDevice sender;
  late GiftDevice recipient;
  late Uint8List file;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    sender = GiftDevice();
    recipient = GiftDevice();
    await sender.seal(id);
    await sender.giveAs(id, 'Alessio');
    file = sender.files.shared.single.bytes;
  });

  test('a picked file adds a sealed letter from the sender', () async {
    recipient.files.letterToPick = file;

    await recipient.receive.pick();

    expect(
      recipient.receiveState.value,
      LetterReceived(
        sender: 'Alessio',
        scheduledFor: giftNow.add(const Duration(days: 1)).toLocal(),
        ready: false,
        added: true,
      ),
    );
    final LetterRow letter = (await recipient.letters()).single;
    expect(letter.id, id);
    expect(letter.sender, 'Alessio');
    expect(letter.openedAt, isNull);
  });

  test('a letter that opens when chosen arrives sealed with its note, and '
      'never notifies', () async {
    const other = '5c9d8e7f-1a2b-4c3d-8e4f-5a6b7c8d9e0f';
    await sender.seal(other, openWhen: 'Open when you feel sad');
    await sender.giveAs(other, 'Alessio');
    recipient.files.letterToPick = sender.files.shared.last.bytes;

    await recipient.receive.pick();
    await pumpEventQueue();

    expect(
      recipient.receiveState.value,
      const LetterReceived(
        sender: 'Alessio',
        scheduledFor: null,
        ready: false,
        added: true,
      ),
    );
    final letter = (await recipient.letters()).single;
    expect(letter.openWhen, 'Open when you feel sad');
    expect(letter.scheduledFor, isNull);
    expect(recipient.notifications.pending, isEmpty);
  });

  test('schedules a notification naming the sender', () async {
    recipient.files.letterToPick = file;

    await recipient.receive.pick();
    await pumpEventQueue();

    expect(recipient.notifications.pending.keys, [id]);
    expect(recipient.notifications.texts[id]?.title, 'From Alessio');
  });

  test('the same file twice adds nothing the second time', () async {
    recipient.files.letterToPick = file;
    await recipient.receive.pick();

    await recipient.receive.pick();

    expect(recipient.receiveState.value?.added, isFalse);
    expect(await recipient.letters(), hasLength(1));
  });

  test('the sender opening their own file adds nothing', () async {
    sender.files.letterToPick = file;

    await sender.receive.pick();

    expect(sender.receiveState.value?.added, isFalse);
    expect((await sender.letters()).single.sender, isNull);
  });

  test('a letter already past its time arrives ready', () async {
    recipient
      ..now = giftNow.add(const Duration(days: 2))
      ..files.letterToPick = file;

    await recipient.receive.pick();

    expect(recipient.receiveState.value?.ready, isTrue);
  });

  test('an invalid file adds nothing', () async {
    recipient.files.letterToPick = Uint8List.fromList([1, 2, 3]);

    await recipient.receive.pick();

    expect(recipient.receiveState.error, isA<InvalidLetterFileError>());
    expect(await recipient.letters(), isEmpty);
  });

  test('a cancelled pick reports nothing', () async {
    await recipient.receive.pick();

    expect(recipient.receiveState, const AsyncData<LetterReceived?>(null));
  });

  test('receives the file opened with the app, once', () async {
    recipient.opened.pending = file;

    await recipient.receive.receiveOpened();
    await recipient.receive.receiveOpened();

    expect(await recipient.letters(), hasLength(1));
    expect(recipient.receiveState.value, isNull);
  });

  test('files opened together are all received', () async {
    final second = GiftDevice();
    const otherId = '5c9d8e7f-1a2b-4c3d-8e4f-5a6b7c8d9e0f';
    await second.seal(otherId);
    await second.giveAs(otherId, 'Bea');
    recipient.files.letterToPick = second.files.shared.single.bytes;
    recipient.opened.pending = file;

    await Future.wait([
      recipient.receive.receiveOpened(),
      recipient.receive.pick(),
    ]);

    expect(
      {for (final l in await recipient.letters()) l.sender},
      {'Alessio', 'Bea'},
    );
  });

  test('a file that is too large is an error', () async {
    recipient.opened.error = const InvalidLetterFileError();

    await recipient.receive.receiveOpened();

    expect(recipient.receiveState.error, isA<InvalidLetterFileError>());
  });
}
