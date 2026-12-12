import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/core/limits.dart';
import 'package:laternote/features/messages/application/give_letter.dart';
import 'package:laternote/features/messages/data/letter_codes.dart';
import 'package:laternote/features/messages/data/letter_file_repository.dart';
import 'package:laternote/features/messages/data/letters_file.dart';

import '../gift_device.dart';

const id = '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e';

void main() {
  late GiftDevice phone;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    phone = GiftDevice();
    await phone.seal(id);
  });

  test('shares a letter file from the trimmed sender', () async {
    expect(await phone.giveAs(id, '  Alessio '), isTrue);

    final file = phone.files.shared.single;
    expect(file.type, LetterFileType.letter);
    expect(file.name, 'Letter from Alessio.laternote');
    expect(file.text, 'A letter from Alessio');
    final letter = decodeGift(file.bytes);
    expect(letter.sender, 'Alessio');
    expect(letter.body, 'Body of $id');
    expect(letter.place, 'Turin');
    expect(phone.giveState.value?.id, id);
  });

  test('keeps the sender copy as it was', () async {
    final before = await phone.letters();

    await phone.giveAs(id, 'Alessio');

    expect(await phone.letters(), before);
  });

  test('remembers the name for next time', () async {
    expect(await phone.container.read(giverNameProvider.future), isNull);

    await phone.giveAs(id, 'Alessio');
    phone.container.invalidate(giverNameProvider);

    expect(await phone.container.read(giverNameProvider.future), 'Alessio');
  });

  test('a name file systems refuse still makes a file name', () {
    expect(
      giftFileName('Letter from A/B: "C"'),
      'Letter from A-B- -C-.laternote',
    );
  });

  for (final (name, sender, problem) in [
    ('a blank name', '  ', ValidationProblem.senderEmpty),
    (
      'a name too long',
      'x' * (maxSenderLength + 1),
      ValidationProblem.senderTooLong,
    ),
  ]) {
    test('refuses $name and shares nothing', () async {
      expect(await phone.giveAs(id, sender), isFalse);

      expect(phone.files.shared, isEmpty);
      expect(
        phone.giveState.error,
        isA<ValidationError>().having((e) => e.problem, 'problem', problem),
      );
    });
  }

  test('validateSender counts code points', () {
    expect(validateSender('🧶' * maxSenderLength), isNull);
    expect(
      validateSender('🧶' * (maxSenderLength + 1)),
      ValidationProblem.senderTooLong,
    );
  });

  test('refuses a ready letter', () async {
    phone.now = phone.now.add(const Duration(days: 2));

    expect(await phone.giveAs(id, 'Alessio'), isFalse);
    expect(phone.files.shared, isEmpty);
    expect(phone.giveState.error, isA<ValidationError>());
  });

  test('refuses a received letter', () async {
    await phone.db
        .update(phone.db.letters)
        .write(
          const LettersCompanion(sender: Value('Someone')),
        );

    expect(await phone.giveAs(id, 'Alessio'), isFalse);
    expect(phone.files.shared, isEmpty);
  });

  test('a failed share is an error', () async {
    phone.files.error = const UnexpectedError();

    expect(await phone.giveAs(id, 'Alessio'), isFalse);
    expect(phone.giveState.error, isA<UnexpectedError>());
  });

  group('as QR codes', () {
    const other = '5c9d8e7f-1a2b-4c3d-8e4f-5a6b7c8d9e0f';

    test('holds the same letter a file does', () async {
      final codes = await phone.give.codes(id, '  Alessio ');

      final parts = LetterCodeParts();
      codes!.forEach(parts.add);
      final letter = decodeGift(parts.gift!);
      expect(letter.sender, 'Alessio');
      expect(letter.body, 'Body of $id');
      expect(letter.place, 'Turin');
      expect(phone.files.shared, isEmpty);
      expect(phone.giveState.value?.id, id);
      expect(await phone.container.read(giverNameProvider.future), 'Alessio');
    });

    test('refuses a blank name and a ready letter', () async {
      expect(await phone.give.codes(id, ' '), isNull);
      expect(phone.giveState.error, isA<ValidationError>());

      phone.now = phone.now.add(const Duration(days: 2));
      expect(await phone.give.codes(id, 'Alessio'), isNull);
      expect(
        phone.giveState.error,
        isA<ValidationError>().having(
          (e) => e.problem,
          'problem',
          ValidationProblem.alreadyOpening,
        ),
      );
    });

    for (final (name, image, audio) in [
      ('an image', Uint8List(3), null),
      ('a voice message', null, Uint8List(3)),
    ]) {
      test('refuses a letter with $name', () async {
        await phone.seal(other, image: image, audio: audio);

        expect(
          await phone.container.read(codeProblemProvider(other).future),
          ValidationProblem.attachmentInCode,
        );
        expect(await phone.give.codes(other, 'Alessio'), isNull);
        expect(
          phone.giveState.error,
          isA<ValidationError>().having(
            (e) => e.problem,
            'problem',
            ValidationProblem.attachmentInCode,
          ),
        );
        expect(await phone.giveAs(other, 'Alessio'), isTrue);
      });
    }

    test('a text-only letter has no problem', () async {
      expect(
        await phone.container.read(codeProblemProvider(id).future),
        isNull,
      );
    });
  });
}
