import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/core/limits.dart';
import 'package:laternote/features/messages/data/letters_file.dart';

const id = '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e';

final letter = LetterRow(
  id: id,
  body: 'For you',
  scheduledFor: DateTime.utc(2030, 1, 2, 9),
  timezone: 'Europe/Rome',
  createdAt: DateTime.utc(2029, 6, 1),
  image: Uint8List.fromList([1, 2, 3]),
  place: 'Turin',
  audio: Uint8List.fromList([4, 5, 6]),
);

Map<String, dynamic> json(Uint8List file) =>
    jsonDecode(utf8.decode(gzip.decode(file))) as Map<String, dynamic>;

/// A valid file with [edit] applied to its JSON.
Uint8List file(void Function(Map<String, dynamic> json) edit) {
  final j = json(encodeGift(letter, 'Alessio'));
  edit(j);
  return Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(j))));
}

Map<String, dynamic> item(Map<String, dynamic> j) =>
    j['letter'] as Map<String, dynamic>;

void main() {
  test('decodes what it encodes, as a letter from the sender', () {
    expect(
      decodeGift(encodeGift(letter, 'Alessio')),
      letter.copyWith(sender: const Value('Alessio')),
    );
  });

  test('never gives away that the sender opened it', () {
    final opened = letter.copyWith(openedAt: Value(DateTime.utc(2030, 2)));

    expect(decodeGift(encodeGift(opened, 'Alessio')).openedAt, isNull);
  });

  test('is compressed, so the text is not readable as is', () {
    final bytes = encodeGift(letter, 'Alessio');

    expect(latin1.decode(bytes), isNot(contains('For you')));
    expect(json(bytes)['format'], 'laternote-letter');
  });

  test('accepts a letter with the largest image and voice message', () {
    final big = letter.copyWith(
      body: 'x' * maxMessageLength,
      image: Value(Uint8List(maxImageBytes)),
      audio: Value(Uint8List(maxAudioBytes)),
    );

    expect(
      decodeGift(encodeGift(big, 'Alessio')).image,
      hasLength(maxImageBytes),
    );
  });

  test('carries a letter that opens when chosen, with its note', () {
    final whenChosen = letter.copyWith(
      scheduledFor: const Value(null),
      openWhen: const Value('Open when you feel sad'),
    );

    expect(
      decodeGift(encodeGift(whenChosen, 'Alessio')),
      whenChosen.copyWith(sender: const Value('Alessio')),
    );
  });

  test('reads a version 1 file, whose letter has a date', () {
    final v1 = file((j) {
      j['version'] = 1;
      item(j).remove('openWhen');
    });

    expect(
      decodeGift(v1),
      letter.copyWith(sender: const Value('Alessio')),
    );
  });

  test('rejects a version 1 file without a time', () {
    final v1 = file((j) {
      j['version'] = 1;
      item(j)['scheduledFor'] = null;
      item(j)['openWhen'] = 'Open when you feel sad';
    });

    expect(() => decodeGift(v1), throwsA(isA<InvalidLetterFileError>()));
  });

  test('rejects a file that unpacks past the limit', () {
    final bomb = Uint8List.fromList(gzip.encode(Uint8List(maxGiftBytes + 1)));

    expect(bomb.length, lessThan(maxGiftBytes));
    expect(() => decodeGift(bomb), throwsA(isA<InvalidLetterFileError>()));
  });

  final invalid = <String, List<int>>{
    'not gzip': utf8.encode('{"format": "laternote-letter"}'),
    'truncated': encodeGift(letter, 'Alessio').sublist(0, 20),
    'empty': [],
    'too large': Uint8List(maxGiftBytes + 1),
    'an export file': gzip.encode(
      encodeLetters([letter], DateTime.utc(2030)),
    ),
    'another format': file((j) => j['format'] = 'laternote-letters'),
    'another version': file((j) => j['version'] = 3),
    'version 0': file((j) => j['version'] = 0),
    'a missing openWhen': file((j) => item(j).remove('openWhen')),
    'no time and no openWhen': file((j) => item(j)['scheduledFor'] = null),
    'a blank openWhen': file((j) {
      item(j)['scheduledFor'] = null;
      item(j)['openWhen'] = ' ';
    }),
    'an openWhen too long': file((j) {
      item(j)['scheduledFor'] = null;
      item(j)['openWhen'] = 'x' * (maxOpenWhenLength + 1);
    }),
    'a missing letter': file((j) => j.remove('letter')),
    'a letter that is not an object': file((j) => j['letter'] = 1),
    'no sender': file((j) => item(j)['sender'] = null),
    'a blank sender': file((j) => item(j)['sender'] = ' '),
    'a sender too long': file(
      (j) => item(j)['sender'] = 'x' * (maxSenderLength + 1),
    ),
    'an opened letter': file(
      (j) => item(j)['openedAt'] = '2030-01-03T00:00:00.000Z',
    ),
    'an id that is not a UUID': file((j) => item(j)['id'] = 'x'),
    'a blank body': file((j) => item(j)['body'] = ' '),
    'an image too large': file(
      (j) => item(j)['image'] = base64Encode(Uint8List(maxImageBytes + 1)),
    ),
  };
  for (final MapEntry(key: name, value: bytes) in invalid.entries) {
    test('rejects $name', () {
      expect(
        () => decodeGift(Uint8List.fromList(bytes)),
        throwsA(isA<InvalidLetterFileError>()),
      );
    });
  }
}
