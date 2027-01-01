import 'dart:convert';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/core/limits.dart';
import 'package:laternote/features/messages/data/letters_file.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/data/sample_attachments_repository.dart';
import 'package:laternote/features/messages/data/sample_letters.dart';
import 'package:uuid/uuid.dart';

import '../sample_attachments.dart';

/// Late on the last day of a month, where "a day away" is easiest to get
/// wrong.
final now = DateTime(2030, 1, 31, 23, 30);

List<LetterRow> newSet() => sampleLetters(
  now: now,
  newId: const Uuid().v4,
  timezone: 'Europe/Rome',
  attachments: sampleAttachments,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final letters = newSet();
  bool isReady(LetterRow l) => !(l.scheduledFor?.isAfter(now) ?? true);
  final single = letters.where((l) => l.capsuleId == null);
  final sealed = single.where((l) => !isReady(l)).toList();
  final ready = single.where((l) => isReady(l) && l.openedAt == null).toList();
  final opened = single.where((l) => l.openedAt != null).toList();

  test('sealed letters open soon, later and when the user chooses', () {
    final waits = [
      for (final l in sealed) ?l.scheduledFor?.difference(now),
    ];
    Matcher between(int from, int to) => predicate<Duration>(
      (d) => d > Duration(days: from) && d <= Duration(days: to),
      'from $from to $to days',
    );
    expect(waits, contains(const Duration(minutes: 2)));
    expect(
      sealed.map((l) => l.scheduledFor),
      contains(DateTime(2030, 2, 1, 9)),
    );
    expect(waits, contains(between(7, 30)));
    expect(waits, contains(between(60, 365)));
    expect(waits, contains(between(366, 1000)));

    final notes = [
      for (final l in sealed)
        if (l.scheduledFor == null) l.openWhen!.length,
    ];
    expect(notes, hasLength(2));
    expect(notes, contains(maxOpenWhenLength));
    expect(notes, contains(lessThan(30)));
  });

  test('ready letters are the user\'s own and received', () {
    expect(ready.map((l) => l.sender), containsAll([null, isNotNull]));
  });

  test('opened letters fill the quilt, some with a reply', () {
    expect(opened.length, greaterThanOrEqualTo(20));
    expect({
      for (final l in opened) l.createdAt.year,
    }, hasLength(greaterThan(2)));
    expect({
      for (final l in opened) (l.openedAt!.year, l.openedAt!.month),
    }, hasLength(greaterThan(6)));
    expect(opened.where((l) => l.reply != null), isNotEmpty);
    expect(opened.where((l) => l.reply == null), isNotEmpty);
  });

  test('each state has every attachment, alone and together', () {
    for (final group in [sealed, ready, opened]) {
      expect(
        {
          for (final l in group)
            (l.image != null, l.audio != null, l.place != null),
        },
        containsAll([
          (true, false, false),
          (false, true, false),
          (false, false, true),
          (true, true, true),
        ]),
      );
    }
  });

  test('capsules are dated, when chosen, ready and opened', () {
    final capsules = <String, List<LetterRow>>{};
    for (final l in letters.where((l) => l.capsuleId != null)) {
      (capsules[l.capsuleId!] ??= []).add(l);
    }
    expect(capsules, hasLength(4));
    final states = <String>{};
    for (final capsule in capsules.values) {
      expect({for (final l in capsule) l.sender}.length, greaterThan(1));
      // They open together.
      expect({
        for (final l in capsule) (l.scheduledFor, l.openWhen, l.openedAt),
      }, hasLength(1));
      final l = capsule.first;
      states.add(
        l.openedAt != null
            ? 'opened'
            : isReady(l)
            ? 'ready'
            : l.scheduledFor == null
            ? 'when chosen'
            : 'dated',
      );
    }
    expect(states, hasLength(4));
  });

  test('texts go from one line to the longest allowed', () {
    final bodies = [for (final l in letters) l.body];
    expect(bodies.map((b) => b.runes.length), contains(maxMessageLength));
    expect(bodies, contains(contains('🧶')));
    expect(bodies.where((b) => '\n\n'.allMatches(b).length > 2), isNotEmpty);
    expect(bodies.where((b) => !b.contains('\n')), isNotEmpty);
  });

  test('every date makes sense', () {
    for (final l in letters) {
      expect(l.createdAt.isBefore(now), isTrue, reason: l.body);
      if (l.scheduledFor case final opens?) {
        expect(opens.isAfter(l.createdAt), isTrue, reason: l.body);
      }
      if (l.openedAt case final opened?) {
        expect(opened.isBefore(l.scheduledFor!), isFalse, reason: l.body);
        expect(opened.isBefore(now), isTrue, reason: l.body);
      }
    }
  });

  test('a database takes the whole set, and so do export and import', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = MessagesRepository(db, () => now, const Uuid().v4);

    expect(await repository.importLetters(letters), letters.length);
    final stored = await repository.exportAll();
    final file = encodeLetters(stored, now);
    await repository.deleteAll();
    expect(
      await repository.importLetters(decodeLetters(file)),
      letters.length,
    );

    final back = await repository.exportAll();
    expect(utf8.decode(encodeLetters(back, now)), utf8.decode(file));
  });

  test('the sample files are an image and an m4a within the limits', () async {
    final (:image, :audio) = sampleAttachments;
    expect(image.length, lessThanOrEqualTo(maxImageBytes));
    final codec = await ui.instantiateImageCodec(image);
    expect((await codec.getNextFrame()).image.width, 1200);

    expect(audio.length, lessThanOrEqualTo(maxAudioBytes));
    expect(ascii.decode(audio.sublist(4, 11)), 'ftypM4A');
  });

  test('a build without the development flavor lacks the files', () async {
    await expectLater(
      SampleAttachmentsRepository(rootBundle).load(),
      throwsA(isA<UnexpectedError>()),
    );
  });
}
