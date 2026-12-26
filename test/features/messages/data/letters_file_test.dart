import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/core/limits.dart';
import 'package:laternote/features/messages/data/letters_file.dart';

final exportedAt = DateTime.utc(2030, 1, 1);

const idA = '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e';
const idB = '5c9d8e7f-1a2b-4c3d-8e4f-5a6b7c8d9e0f';

final letters = [
  LetterRow(
    id: idA,
    body: 'Dear me',
    scheduledFor: DateTime.utc(2030, 1, 2, 9),
    timezone: 'Europe/Rome',
    createdAt: DateTime.utc(2029, 6, 1),
  ),
  LetterRow(
    id: idB,
    body: 'Ciao',
    scheduledFor: DateTime.utc(2029, 12, 1),
    timezone: 'America/New_York',
    createdAt: DateTime.utc(2029, 6, 2),
    openedAt: DateTime.utc(2029, 12, 2),
    image: Uint8List.fromList([1, 2, 3]),
    place: 'On the balcony, Turin',
    audio: Uint8List.fromList([4, 5, 6]),
    sender: 'Alessio',
  ),
];

/// A valid file with [edit] applied to its JSON.
Uint8List file(void Function(Map<String, dynamic> json) edit) {
  final json = jsonDecode(
    utf8.decode(encodeLetters(letters, exportedAt)),
  ) as Map<String, dynamic>;
  edit(json);
  return utf8.encode(jsonEncode(json));
}

Map<String, dynamic> first(Map<String, dynamic> json) =>
    (json['letters'] as List).first as Map<String, dynamic>;

void main() {
  test('decodes what it encodes', () {
    expect(decodeLetters(encodeLetters(letters, exportedAt)), letters);
  });

  test('carries letters that open when chosen, sealed and opened', () {
    final whenChosen = [
      letters.first.copyWith(
        scheduledFor: const Value(null),
        openWhen: const Value('Open when you feel sad'),
      ),
      letters.last.copyWith(openWhen: const Value('Open when it snows')),
    ];

    expect(decodeLetters(encodeLetters(whenChosen, exportedAt)), whenChosen);
  });

  test('trims an "open when…" note and accepts the longest', () {
    final note = 'x' * maxOpenWhenLength;
    final decoded = decodeLetters(
      file((j) {
        first(j)['scheduledFor'] = null;
        first(j)['openWhen'] = ' $note ';
      }),
    );

    expect(decoded.first.openWhen, note);
    expect(decoded.first.scheduledFor, isNull);
  });

  test('reads a version 5 file as letters that all have a date', () {
    final decoded = decodeLetters(
      file((j) {
        j['version'] = 5;
        for (final l in j['letters'] as List) {
          (l as Map).remove('openWhen');
        }
      }),
    );

    expect(decoded, letters);
  });

  test('ignores notes in a version 5 file', () {
    final decoded = decodeLetters(
      file((j) {
        j['version'] = 5;
        first(j)['openWhen'] = 'Open when you feel sad';
      }),
    );

    expect(decoded.first.openWhen, isNull);
  });

  test('writes images in base64', () {
    final json = utf8.decode(encodeLetters(letters, exportedAt));

    expect(json, contains('"image":null'));
    expect(json, contains('"image":"${base64Encode([1, 2, 3])}"'));
  });

  test('writes audio in base64', () {
    final json = utf8.decode(encodeLetters(letters, exportedAt));

    expect(json, contains('"audio":null'));
    expect(json, contains('"audio":"${base64Encode([4, 5, 6])}"'));
  });

  test('writes senders', () {
    final json = utf8.decode(encodeLetters(letters, exportedAt));

    expect(json, contains('"sender":null'));
    expect(json, contains('"sender":"Alessio"'));
  });

  test('reads a version 4 file as the user\'s own letters', () {
    final decoded = decodeLetters(
      file((j) {
        j['version'] = 4;
        for (final l in j['letters'] as List) {
          (l as Map).remove('sender');
        }
      }),
    );

    expect(decoded, [
      for (final l in letters) l.copyWith(sender: const Value(null)),
    ]);
  });

  test('ignores senders in a version 4 file', () {
    final decoded = decodeLetters(file((j) => j['version'] = 4));

    expect(decoded.map((l) => l.sender), everyElement(isNull));
  });

  test('trims a sender and accepts the longest', () {
    final sender = 'x' * maxSenderLength;
    final decoded = decodeLetters(
      file((j) => first(j)['sender'] = ' $sender '),
    );

    expect(decoded.first.sender, sender);
  });

  test('reads a version 3 file as letters with no audio', () {
    final decoded = decodeLetters(
      file((j) {
        j['version'] = 3;
        for (final l in j['letters'] as List) {
          (l as Map)
            ..remove('audio')
            ..remove('sender');
        }
      }),
    );

    expect(decoded, [
      for (final l in letters)
        l.copyWith(audio: const Value(null), sender: const Value(null)),
    ]);
  });

  test('accepts audio of the largest size', () {
    final decoded = decodeLetters(
      file((j) => first(j)['audio'] = base64Encode(Uint8List(maxAudioBytes))),
    );

    expect(decoded.first.audio, hasLength(maxAudioBytes));
  });

  test('writes places', () {
    final json = utf8.decode(encodeLetters(letters, exportedAt));

    expect(json, contains('"place":null'));
    expect(json, contains('"place":"On the balcony, Turin"'));
  });

  test('reads a version 2 file as letters with no place', () {
    final decoded = decodeLetters(
      file((j) {
        j['version'] = 2;
        for (final l in j['letters'] as List) {
          (l as Map)
            ..remove('place')
            ..remove('audio')
            ..remove('sender');
        }
      }),
    );

    expect(decoded, [
      for (final l in letters)
        l.copyWith(
          place: const Value(null),
          audio: const Value(null),
          sender: const Value(null),
        ),
    ]);
  });

  test('ignores places in a version 2 file', () {
    final decoded = decodeLetters(file((j) => j['version'] = 2));

    expect(decoded.map((l) => l.place), everyElement(isNull));
    expect(decoded.last.image, letters.last.image);
  });

  test('accepts a place of the longest length', () {
    final place = 'x' * maxPlaceLength;
    final decoded = decodeLetters(file((j) => first(j)['place'] = place));

    expect(decoded.first.place, place);
  });

  test('trims a place before checking its length', () {
    final place = 'x' * maxPlaceLength;
    final decoded = decodeLetters(file((j) => first(j)['place'] = ' $place '));

    expect(decoded.first.place, place);
  });

  test('reads a version 1 file as letters with no image', () {
    final decoded = decodeLetters(
      file((j) {
        j['version'] = 1;
        for (final l in j['letters'] as List) {
          (l as Map)
            ..remove('image')
            ..remove('place')
            ..remove('audio')
            ..remove('sender');
        }
      }),
    );

    expect(decoded, [
      for (final l in letters)
        l.copyWith(
          image: const Value(null),
          place: const Value(null),
          audio: const Value(null),
          sender: const Value(null),
        ),
    ]);
  });

  test('ignores images and places in a version 1 file', () {
    final decoded = decodeLetters(file((j) => j['version'] = 1));

    expect(decoded.map((l) => l.image), everyElement(isNull));
    expect(decoded.map((l) => l.place), everyElement(isNull));
  });

  test('accepts an image of the largest size', () {
    final image = Uint8List(maxImageBytes);
    final decoded = decodeLetters(
      file((j) => first(j)['image'] = base64Encode(image)),
    );

    expect(decoded.first.image, hasLength(maxImageBytes));
  });

  test('writes times in UTC', () {
    final local = [letters.first.copyWith(scheduledFor: Value(DateTime(2030)))];
    final json = utf8.decode(encodeLetters(local, exportedAt));

    expect(
      json,
      contains('"scheduledFor":"${DateTime(2030).toUtc().toIso8601String()}"'),
    );
  });

  test('accepts an offset time', () {
    final decoded = decodeLetters(
      file((j) => first(j)['scheduledFor'] = '2030-01-02T10:00:00+01:00'),
    );

    expect(decoded.first.scheduledFor, DateTime.utc(2030, 1, 2, 9));
  });

  final invalid = <String, List<int>>{
    'not JSON': utf8.encode('{"letters": ['),
    'not UTF-8': [0xff, 0xfe, 0x00],
    'another format': file((j) => j['format'] = 'other'),
    'another version': file((j) => j['version'] = 9),
    'a missing openWhen': file((j) => first(j).remove('openWhen')),
    'an openWhen of the wrong type': file((j) => first(j)['openWhen'] = 3),
    'a blank openWhen': file((j) => first(j)['openWhen'] = '  '),
    'an openWhen too long': file(
      (j) => first(j)['openWhen'] = 'x' * (maxOpenWhenLength + 1),
    ),
    'no time and no openWhen': file((j) => first(j)['scheduledFor'] = null),
    'no time on an opened letter': file((j) {
      (j['letters'] as List)[1]['scheduledFor'] = null;
      (j['letters'] as List)[1]['openWhen'] = 'Open when you feel sad';
    }),
    'no time in a version 5 file': file((j) {
      j['version'] = 5;
      first(j)['scheduledFor'] = null;
      first(j)['openWhen'] = 'Open when you feel sad';
    }),
    'a missing sender': file((j) => first(j).remove('sender')),
    'a sender of the wrong type': file((j) => first(j)['sender'] = 3),
    'a blank sender': file((j) => first(j)['sender'] = '  '),
    'a sender too long': file(
      (j) => first(j)['sender'] = 'x' * (maxSenderLength + 1),
    ),
    'version 0': file((j) => j['version'] = 0),
    'a version that is not a number': file((j) => j['version'] = '5'),
    'a missing place': file((j) => first(j).remove('place')),
    'a place of the wrong type': file((j) => first(j)['place'] = 3),
    'an empty place': file((j) => first(j)['place'] = ''),
    'a blank place': file((j) => first(j)['place'] = '  '),
    'a place too long': file(
      (j) => first(j)['place'] = 'x' * (maxPlaceLength + 1),
    ),
    'a missing image': file((j) => first(j).remove('image')),
    'an image that is not base64': file((j) => first(j)['image'] = '%%%'),
    'an image of the wrong type': file((j) => first(j)['image'] = 3),
    'an empty image': file((j) => first(j)['image'] = ''),
    'an image too large': file(
      (j) => first(j)['image'] = base64Encode(Uint8List(maxImageBytes + 1)),
    ),
    'missing audio': file((j) => first(j).remove('audio')),
    'audio that is not base64': file((j) => first(j)['audio'] = '%%%'),
    'audio of the wrong type': file((j) => first(j)['audio'] = 3),
    'empty audio': file((j) => first(j)['audio'] = ''),
    'audio too large': file(
      (j) => first(j)['audio'] = base64Encode(Uint8List(maxAudioBytes + 1)),
    ),
    'letters missing': file((j) => j.remove('letters')),
    'a letter that is not an object': file((j) => j['letters'] = [1]),
    'a missing field': file((j) => first(j).remove('timezone')),
    'a field of the wrong type': file((j) => first(j)['body'] = 3),
    'an empty id': file((j) => first(j)['id'] = ''),
    'an id that is not a UUID': file((j) => first(j)['id'] = 'not-a-uuid'),
    'an id with more than a UUID': file((j) => first(j)['id'] = '$idA/x'),
    'an empty body': file((j) => first(j)['body'] = ''),
    'a blank body': file((j) => first(j)['body'] = ' \n '),
    'a body too long': file(
      (j) => first(j)['body'] = 'x' * (maxMessageLength + 1),
    ),
    'a body of too many emoji': file(
      (j) => first(j)['body'] = '🧶' * (maxMessageLength + 1),
    ),
    'a bad date': file((j) => first(j)['createdAt'] = 'yesterday'),
    'a date without zone': file(
      (j) => first(j)['createdAt'] = '2029-06-01T00:00:00',
    ),
    'a repeated id': file((j) => (j['letters'] as List)[1]['id'] = idA),
  };
  for (final MapEntry(key: name, value: bytes) in invalid.entries) {
    test('rejects $name', () {
      expect(
        () => decodeLetters(Uint8List.fromList(bytes)),
        throwsA(isA<InvalidFileError>()),
      );
    });
  }

  group('replies', () {
    final replied = [
      letters.first.copyWith(
        openedAt: Value(DateTime.utc(2030, 1, 3)),
        reply: const Value('We made it'),
        repliedAt: Value(DateTime.utc(2031, 6)),
      ),
      letters.last,
    ];

    Uint8List replyFile(void Function(Map<String, dynamic> json) edit) {
      final json = jsonDecode(
        utf8.decode(encodeLetters(replied, exportedAt)),
      ) as Map<String, dynamic>;
      edit(json);
      return utf8.encode(jsonEncode(json));
    }

    test('are kept', () {
      expect(decodeLetters(encodeLetters(replied, exportedAt)), replied);
    });

    test('accept the longest, trimmed', () {
      final reply = '🧶' * maxReplyLength;
      final decoded = decodeLetters(
        replyFile((j) => first(j)['reply'] = ' $reply\n'),
      );

      expect(decoded.first.reply, reply);
    });

    test('are none in a version 7 file', () {
      final decoded = decodeLetters(
        file((j) {
          j['version'] = 7;
          for (final l in j['letters'] as List) {
            (l as Map)
              ..remove('reply')
              ..remove('repliedAt');
          }
        }),
      );

      expect(decoded, letters);
    });

    for (final (reason, edit)
        in <(String, void Function(Map<String, dynamic>))>[
          ('no time', (l) => l['repliedAt'] = null),
          ('a time and no text', (l) => l['reply'] = null),
          ('a time without a zone', (l) => l['repliedAt'] = '2031-06-01'),
          ('a time of the wrong type', (l) => l['repliedAt'] = 3),
          ('a blank text', (l) => l['reply'] = ' '),
          (
            'a text over the limit',
            (l) => l['reply'] = 'x' * (maxReplyLength + 1),
          ),
          ('a letter never opened', (l) => l['openedAt'] = null),
          ('a received letter', (l) => l['sender'] = 'Ada'),
          ('a missing text field', (l) => l.remove('reply')),
          ('a missing time field', (l) => l.remove('repliedAt')),
        ]) {
      test('with $reason are refused', () {
        expect(
          () => decodeLetters(replyFile((j) => edit(first(j)))),
          throwsA(isA<InvalidFileError>()),
        );
      });
    }
  });

  group('capsules', () {
    final inCapsule = [
      letters.first,
      letters.last.copyWith(
        capsuleId: const Value(idA),
        capsuleName: const Value('Wedding'),
      ),
    ];

    Uint8List capsuleFile(void Function(Map<String, dynamic> letter) edit) {
      final json = jsonDecode(
        utf8.decode(encodeLetters(inCapsule, exportedAt)),
      ) as Map<String, dynamic>;
      edit((json['letters'] as List).last as Map<String, dynamic>);
      return utf8.encode(jsonEncode(json));
    }

    test('are kept', () {
      expect(decodeLetters(encodeLetters(inCapsule, exportedAt)), inCapsule);
    });

    test('are none in a version 6 file', () {
      final decoded = decodeLetters(
        file((j) {
          j['version'] = 6;
          for (final l in j['letters'] as List) {
            (l as Map)
              ..remove('capsuleId')
              ..remove('capsuleName');
          }
        }),
      );

      expect(decoded, letters);
    });

    for (final (reason, edit)
        in <(String, void Function(Map<String, dynamic>))>[
          ('an ID that is not a UUID', (l) => l['capsuleId'] = 'wedding'),
          ('an ID without a name', (l) => l['capsuleName'] = null),
          ('a name without an ID', (l) => l['capsuleId'] = null),
          ('a blank name', (l) => l['capsuleName'] = ' '),
          (
            'a name over the limit',
            (l) => l['capsuleName'] = 'x' * (maxCapsuleNameLength + 1),
          ),
          ('no sender', (l) => l['sender'] = null),
          ('a missing field', (l) => l.remove('capsuleId')),
        ]) {
      test('with $reason are refused', () {
        expect(
          () => decodeLetters(capsuleFile(edit)),
          throwsA(isA<InvalidFileError>()),
        );
      });
    }
  });
}
