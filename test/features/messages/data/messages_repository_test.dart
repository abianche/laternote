import 'dart:typed_data';

import 'package:drift/drift.dart'
    show ApplyInterceptor, QueryExecutor, QueryInterceptor, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/core/limits.dart';
import 'package:laternote/features/messages/data/available_message.dart';
import 'package:laternote/features/messages/data/capsule_draft_repository.dart';
import 'package:laternote/features/messages/data/letters_file.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/data/scheduled_message.dart';

/// The ID of the [n]th letter sealed in a test.
String idOf(int n) => '00000000-0000-4000-8000-${'$n'.padLeft(12, '0')}';

/// Deletes, then fails, so only a rollback brings the rows back.
class _FailAfterDelete extends QueryInterceptor {
  @override
  Future<int> runDelete(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    await super.runDelete(executor, statement, args);
    throw Exception('disk error');
  }
}

void main() {
  late AppDatabase db;
  late DateTime now;
  late int ids;
  late MessagesRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    now = DateTime.utc(2030, 1, 1, 12);
    ids = 0;
    repository = MessagesRepository(db, () => now, () => idOf(++ids));
  });

  tearDown(() => db.close());

  /// Seals a letter opening [after] from now and returns its id.
  Future<String> seal(Duration after, {String body = 'Dear me'}) async {
    await repository.createScheduledMessage(
      body: body,
      scheduledFor: now.add(after),
      timezone: 'Europe/Rome',
    );
    return idOf(ids);
  }

  group('createScheduledMessage', () {
    test('saves body, UTC time, zone and seal time', () async {
      final at = DateTime(2030, 1, 2, 9, 30);
      await repository.createScheduledMessage(
        body: 'Hello future me',
        scheduledFor: at,
        timezone: 'Europe/Rome',
      );

      final row = await db.select(db.letters).getSingle();
      expect(row.id, idOf(1));
      expect(row.body, 'Hello future me');
      expect(row.scheduledFor!.isAtSameMomentAs(at), isTrue);
      expect(row.timezone, 'Europe/Rome');
      expect(row.createdAt.isAtSameMomentAs(now), isTrue);
      expect(row.openedAt, isNull);
    });

    test('rejects a place over the length limit', () async {
      await expectLater(
        repository.createScheduledMessage(
          body: 'Hi',
          scheduledFor: now.add(const Duration(hours: 1)),
          timezone: 'Europe/Rome',
          place: 'x' * (maxPlaceLength + 1),
        ),
        throwsA(isA<UnexpectedError>()),
      );
      expect(await db.select(db.letters).get(), isEmpty);
    });

    test('rejects a time that is not in the future', () async {
      await expectLater(
        seal(Duration.zero),
        throwsA(
          isA<ValidationError>().having(
            (e) => e.problem,
            'problem',
            ValidationProblem.deliveryInPast,
          ),
        ),
      );
      expect(await db.select(db.letters).get(), isEmpty);
    });

    test('each seal is a new letter', () async {
      await seal(const Duration(days: 1));
      await seal(const Duration(days: 1));

      expect(await db.select(db.letters).get(), hasLength(2));
    });

    test('a storage failure maps to UnexpectedError', () async {
      await expectLater(
        seal(const Duration(days: 1), body: ''),
        throwsA(isA<UnexpectedError>()),
      );
    });
  });

  group('deleteScheduledMessage', () {
    test('deletes a letter before it is ready', () async {
      final id = await seal(const Duration(hours: 1));

      await repository.deleteScheduledMessage(id);

      expect(await db.select(db.letters).get(), isEmpty);
    });

    test('a ready letter is not deleted', () async {
      final id = await seal(const Duration(hours: 1));
      now = now.add(const Duration(hours: 1));

      await expectLater(
        repository.deleteScheduledMessage(id),
        throwsA(
          isA<ValidationError>().having(
            (e) => e.problem,
            'problem',
            ValidationProblem.alreadyOpening,
          ),
        ),
      );
      expect(await db.select(db.letters).get(), hasLength(1));
    });

    test('an unknown id is rejected', () async {
      await expectLater(
        repository.deleteScheduledMessage('nope'),
        throwsA(isA<ValidationError>()),
      );
    });
  });

  group('deleteOpenedMessage', () {
    test('deletes an opened letter with its whole row', () async {
      await repository.createScheduledMessage(
        body: 'Dear me',
        scheduledFor: now.add(const Duration(hours: 1)),
        timezone: 'Europe/Rome',
        image: Uint8List.fromList([1, 2, 3]),
        place: 'Rome',
        audio: Uint8List.fromList([4, 5]),
      );
      final id = idOf(ids);
      final kept = await seal(const Duration(hours: 1));
      now = now.add(const Duration(hours: 1));
      await repository.markOpened(id);

      await repository.deleteOpenedMessage(id);

      final rows = await db.select(db.letters).get();
      expect(rows.map((r) => r.id), [kept]);
    });

    test('an unopened ready letter is not deleted', () async {
      final id = await seal(const Duration(hours: 1));
      now = now.add(const Duration(hours: 1));

      await expectLater(
        repository.deleteOpenedMessage(id),
        throwsA(
          isA<ValidationError>().having(
            (e) => e.problem,
            'problem',
            ValidationProblem.notOpenedYet,
          ),
        ),
      );
      expect(await db.select(db.letters).get(), hasLength(1));
    });

    test('a sealed letter is not deleted', () async {
      final id = await seal(const Duration(hours: 1));

      await expectLater(
        repository.deleteOpenedMessage(id),
        throwsA(isA<ValidationError>()),
      );
      expect(await db.select(db.letters).get(), hasLength(1));
    });

    test('an unknown id is rejected', () async {
      await expectLater(
        repository.deleteOpenedMessage('nope'),
        throwsA(isA<ValidationError>()),
      );
    });
  });

  group('listUpcoming', () {
    test('lists letters not ready yet, soonest first, in local time', () async {
      final later = await seal(const Duration(days: 2));
      final sooner = await seal(const Duration(days: 1));
      final ready = await seal(const Duration(hours: 1));
      now = now.add(const Duration(hours: 1));

      final upcoming = await repository.listUpcoming();

      expect(upcoming.map((m) => m.id), [sooner, later]);
      expect(upcoming.map((m) => m.id), isNot(contains(ready)));
      expect(
        upcoming.first,
        ScheduledMessage(
          id: sooner,
          scheduledFor: DateTime.utc(2030, 1, 2, 12).toLocal(),
          timezone: 'Europe/Rome',
          createdAt: DateTime.utc(2030, 1, 1, 12).toLocal(),
        ),
      );
    });
  });

  group('listAvailable', () {
    test('lists ready letters, newest first, new until opened', () async {
      final older = await seal(const Duration(hours: 1));
      final newer = await seal(const Duration(hours: 2));
      await seal(const Duration(days: 1));
      now = now.add(const Duration(hours: 2));
      await repository.markOpened(older);

      final items = await repository.listAvailable();

      expect(items.map((m) => m.id), [newer, older]);
      expect(
        items.first,
        InboxItem(
          id: newer,
          createdAt: DateTime.utc(2030, 1, 1, 12).toLocal(),
          scheduledFor: DateTime.utc(2030, 1, 1, 14).toLocal(),
          openedAt: null,
        ),
      );
      expect(items.last.isNew, isFalse);
    });

    test('gives times in the device zone, so the year can differ from '
        'UTC', () async {
      final written = DateTime.utc(2029, 12, 31, 23, 30);
      now = written;
      final id = await seal(const Duration(hours: 1));
      now = now.add(const Duration(hours: 1));
      await repository.markOpened(id);

      final item = (await repository.listAvailable()).single;

      expect(item.createdAt.isUtc, isFalse);
      expect(item.openedAt!.isUtc, isFalse);
      // Thirty minutes before New Year in UTC is already 2030 in a zone at
      // least half an hour ahead of it.
      final ahead = written.toLocal().timeZoneOffset.inMinutes >= 30;
      expect(item.createdAt.year, ahead ? 2030 : 2029);
      expect(item.createdAt.isAtSameMomentAs(written), isTrue);
    });

    test('gives the place of opened letters only', () async {
      for (final hours in [1, 2]) {
        await repository.createScheduledMessage(
          body: 'Hi',
          scheduledFor: now.add(Duration(hours: hours)),
          timezone: 'Europe/Rome',
          place: 'Rome',
        );
      }
      now = now.add(const Duration(hours: 2));
      await repository.markOpened(idOf(1));

      final items = await repository.listAvailable();

      expect(
        {for (final m in items) m.id: m.place},
        {
          idOf(2): null,
          idOf(1): 'Rome',
        },
      );
    });

    test('gives the first line and what is attached, for opened letters '
        'only', () async {
      final bytes = Uint8List.fromList([1, 2, 3]);
      for (final (image, audio) in [
        (bytes, null),
        (null, bytes),
        (null, null),
        (bytes, bytes),
      ]) {
        await repository.createScheduledMessage(
          body: '\n  \r\n The sea is warm. \r\nMore',
          scheduledFor: now.add(const Duration(hours: 1)),
          timezone: 'Europe/Rome',
          image: image,
          audio: audio,
        );
      }
      now = now.add(const Duration(hours: 1));
      for (final n in [1, 2, 3]) {
        await repository.markOpened(idOf(n));
      }

      expect(
        {
          for (final m in await repository.listAvailable())
            m.id: (m.firstLine, m.hasImage, m.hasAudio),
        },
        {
          idOf(1): ('The sea is warm.', true, false),
          idOf(2): ('The sea is warm.', false, true),
          idOf(3): ('The sea is warm.', false, false),
          idOf(4): (null, false, false),
        },
      );
    });

    test('cuts a long first line', () async {
      final id = await seal(const Duration(hours: 1), body: 'x' * 5000);
      now = now.add(const Duration(hours: 1));
      await repository.markOpened(id);

      expect(
        (await repository.listAvailable()).single.firstLine,
        'x' * 200,
      );
    });

    test('never selects the text, place or attachments of new letters, nor '
        'the files of opened ones', () async {
      final log = _SelectLog();
      final logged = AppDatabase(NativeDatabase.memory().interceptWith(log));
      addTearDown(logged.close);
      final repository = MessagesRepository(logged, () => now, () => idOf(1));
      await repository.createScheduledMessage(
        body: 'Secret',
        scheduledFor: now.add(const Duration(hours: 1)),
        timezone: 'Europe/Rome',
        image: Uint8List(1),
        place: 'Rome',
        audio: Uint8List(1),
      );
      now = now.add(const Duration(hours: 1));
      log.rows.clear();

      await repository.listAvailable();
      final fresh = log.rows.single.values;
      expect(fresh, isNot(anyElement(anyOf('Secret', 'Rome', 1))));
      expect(fresh, isNot(anyElement(isA<Uint8List>())));

      await repository.markOpened(idOf(1));
      log.rows.clear();
      await repository.listAvailable();
      final opened = log.rows.single.values;
      expect(opened, containsAll(['Secret', 'Rome', 1]));
      expect(opened, isNot(anyElement(isA<Uint8List>())));
    });
  });

  group('getAvailable', () {
    test('the body is hidden until the letter is ready', () async {
      final id = await seal(const Duration(hours: 1));

      expect(await repository.getAvailable(id), isNull);

      now = now.add(const Duration(hours: 1));
      expect(
        await repository.getAvailable(id),
        AvailableMessage(
          id: id,
          body: 'Dear me',
          scheduledFor: DateTime.utc(2030, 1, 1, 13).toLocal(),
          timezone: 'Europe/Rome',
          createdAt: DateTime.utc(2030, 1, 1, 12).toLocal(),
          openedAt: null,
        ),
      );
    });

    test('returns the image sealed with the letter', () async {
      final image = Uint8List.fromList([1, 2, 3]);
      await repository.createScheduledMessage(
        body: 'Look',
        scheduledFor: now.add(const Duration(hours: 1)),
        timezone: 'Europe/Rome',
        image: image,
      );
      now = now.add(const Duration(hours: 1));

      expect((await repository.getAvailable(idOf(1)))!.image, image);
      expect((await db.select(db.letters).getSingle()).image, image);
    });

    test('a letter sealed without an image has none', () async {
      final id = await seal(const Duration(hours: 1));
      now = now.add(const Duration(hours: 1));

      expect((await repository.getAvailable(id))!.image, isNull);
    });

    test('returns the place sealed with the letter', () async {
      await repository.createScheduledMessage(
        body: 'Hi',
        scheduledFor: now.add(const Duration(hours: 1)),
        timezone: 'Europe/Rome',
        place: 'On the balcony, Turin',
      );
      now = now.add(const Duration(hours: 1));

      expect(
        (await repository.getAvailable(idOf(1)))!.place,
        'On the balcony, Turin',
      );
    });

    test('a letter sealed without a place has none', () async {
      final id = await seal(const Duration(hours: 1));
      now = now.add(const Duration(hours: 1));

      expect((await repository.getAvailable(id))!.place, isNull);
    });

    test('an unknown or malformed id is not available', () async {
      expect(await repository.getAvailable('nope'), isNull);
    });
  });

  group('markOpened', () {
    test('records the first open only', () async {
      final id = await seal(const Duration(hours: 1));
      now = now.add(const Duration(hours: 1));

      await repository.markOpened(id);
      final first = now;
      now = now.add(const Duration(days: 3));
      await repository.markOpened(id);

      final message = await repository.getAvailable(id);
      expect(message!.openedAt, first.toLocal());
    });

    test('ignores a letter that is not ready', () async {
      final id = await seal(const Duration(hours: 1));

      await repository.markOpened(id);

      final row = await db.select(db.letters).getSingle();
      expect(row.openedAt, isNull);
    });
  });

  test('deleteAll deletes every letter and returns their IDs', () async {
    final opened = await seal(const Duration(hours: 1));
    final fresh = await seal(const Duration(hours: 2));
    final sealed = await seal(const Duration(days: 9));
    now = now.add(const Duration(hours: 3));
    await repository.markOpened(opened);

    expect(await repository.deleteAll(), {opened, fresh, sealed});

    expect(await db.select(db.letters).get(), isEmpty);
    expect(await repository.deleteAll(), isEmpty);
  });

  test('a deleteAll that fails keeps every letter', () async {
    final failing = AppDatabase(
      NativeDatabase.memory().interceptWith(_FailAfterDelete()),
    );
    addTearDown(failing.close);
    final repository = MessagesRepository(failing, () => now, () => idOf(1));
    await repository.createScheduledMessage(
      body: 'Dear me',
      scheduledFor: now.add(const Duration(days: 1)),
      timezone: 'Europe/Rome',
    );

    await expectLater(
      repository.deleteAll(),
      throwsA(isA<UnexpectedError>()),
    );

    expect(await repository.letterIds(), {idOf(1)});
  });

  group('exportAll and importLetters', () {
    LetterRow letter(String id, {DateTime? openedAt}) => LetterRow(
      id: id,
      body: 'Body of $id',
      scheduledFor: DateTime.utc(2030, 1, 2, 9),
      timezone: 'Europe/Rome',
      createdAt: DateTime.utc(2029, 6, 1),
      openedAt: openedAt,
    );

    test('exports every letter with its content', () async {
      await seal(const Duration(hours: 1), body: 'Later');
      await seal(const Duration(days: 1), body: 'Much later');

      final letters = await repository.exportAll();

      expect(letters.map((l) => l.body), ['Later', 'Much later']);
    });

    test('adds only letters it does not have yet', () async {
      final read = DateTime.utc(2030, 1, 3);

      expect(await repository.importLetters([letter('a'), letter('b')]), 2);
      expect(
        await repository.importLetters([
          letter('a', openedAt: read),
          letter('c', openedAt: read),
        ]),
        1,
      );

      final rows = await db.select(db.letters).get();
      expect(rows.map((r) => r.id), unorderedEquals(['a', 'b', 'c']));
      final a = rows.firstWhere((r) => r.id == 'a');
      expect(a.openedAt, isNull, reason: 'a stored letter is not changed');
    });

    test('the longest letter in emoji survives export and import', () async {
      final body = '🧶' * maxMessageLength;
      await seal(const Duration(hours: 1), body: body);
      final file = encodeLetters(await repository.exportAll(), now);
      await db.delete(db.letters).go();

      expect(await repository.importLetters(decodeLetters(file)), 1);
      expect((await db.select(db.letters).getSingle()).body, body);
    });

    test('a letter with a place survives export and import', () async {
      await repository.createScheduledMessage(
        body: 'Hi',
        scheduledFor: now.add(const Duration(hours: 1)),
        timezone: 'Europe/Rome',
        place: 'On the balcony, Turin',
      );
      final file = encodeLetters(await repository.exportAll(), now);
      await db.delete(db.letters).go();

      expect(await repository.importLetters(decodeLetters(file)), 1);
      expect(
        (await db.select(db.letters).getSingle()).place,
        'On the balcony, Turin',
      );
    });

    test('a letter with audio survives export and import', () async {
      final audio = Uint8List.fromList([1, 2, 3]);
      await repository.createScheduledMessage(
        body: 'Hi',
        scheduledFor: now.add(const Duration(hours: 1)),
        timezone: 'Europe/Rome',
        audio: audio,
      );
      final file = encodeLetters(await repository.exportAll(), now);
      await db.delete(db.letters).go();

      expect(await repository.importLetters(decodeLetters(file)), 1);
      expect((await db.select(db.letters).getSingle()).audio, audio);
    });
  });

  group('audio', () {
    final audio = Uint8List.fromList([1, 2, 3]);

    test('is returned only once the letter is ready', () async {
      await repository.createScheduledMessage(
        body: 'Hi',
        scheduledFor: now.add(const Duration(hours: 1)),
        timezone: 'Europe/Rome',
        audio: audio,
      );
      expect(await repository.getAvailable(idOf(1)), isNull);

      now = now.add(const Duration(hours: 1));
      expect((await repository.getAvailable(idOf(1)))!.audio, audio);
    });

    test('a letter sealed without it has none', () async {
      final id = await seal(const Duration(hours: 1));
      now = now.add(const Duration(hours: 1));

      expect((await repository.getAvailable(id))!.audio, isNull);
    });

    test('is never read by the lists', () async {
      final log = _SelectLog();
      final logged = AppDatabase(NativeDatabase.memory().interceptWith(log));
      addTearDown(logged.close);
      final repository = MessagesRepository(logged, () => now, () => idOf(1));
      await repository.createScheduledMessage(
        body: 'Hi',
        scheduledFor: now.add(const Duration(hours: 1)),
        timezone: 'Europe/Rome',
        audio: audio,
      );
      log.rows.clear();

      expect(await repository.listUpcoming(), hasLength(1));
      now = now.add(const Duration(hours: 1));
      expect(await repository.listAvailable(), hasLength(1));

      expect(log.rows, hasLength(2));
      for (final row in log.rows) {
        expect(row.values, isNot(anyElement(isA<Uint8List>())));
      }
    });
  });

  group('received letters', () {
    final received = LetterRow(
      id: idOf(99),
      body: 'For you',
      scheduledFor: DateTime.utc(2030, 1, 2, 12),
      timezone: 'Europe/Rome',
      createdAt: DateTime.utc(2029, 6, 1),
      place: 'Turin',
      sender: 'Alessio',
    );

    test('are listed with their sender, own letters with none', () async {
      final own = await seal(const Duration(hours: 1));
      await repository.importLetters([received]);

      expect(
        {for (final m in await repository.listUpcoming()) m.id: m.sender},
        {own: null, received.id: 'Alessio'},
      );

      now = DateTime.utc(2030, 1, 3);
      expect(
        {for (final m in await repository.listAvailable()) m.id: m.sender},
        {own: null, received.id: 'Alessio'},
      );
      expect(
        (await repository.getAvailable(received.id))?.sender,
        'Alessio',
      );
    });

    test('never show their place before they are read', () async {
      await repository.importLetters([received]);
      now = DateTime.utc(2030, 1, 3);

      expect((await repository.listAvailable()).single.place, isNull);
    });

    test('survive export and import with their sender', () async {
      await repository.importLetters([received]);
      final file = encodeLetters(await repository.exportAll(), now);
      await db.delete(db.letters).go();

      expect(await repository.importLetters(decodeLetters(file)), 1);
      final row = await db.select(db.letters).getSingle();
      expect(row.sender, 'Alessio');
      expect(row.body, received.body);
    });

    test('are added once, however many times the file comes', () async {
      final file = encodeGift(
        received.copyWith(sender: const Value(null)),
        'Alessio',
      );

      expect(await repository.importLetters([decodeGift(file)]), 1);
      expect(await repository.importLetters([decodeGift(file)]), 0);
    });
  });

  group('getToGive', () {
    test('returns an own sealed letter with its content', () async {
      final id = await seal(const Duration(hours: 1), body: 'For you');

      final letter = await repository.getToGive(id);

      expect(letter?.body, 'For you');
      expect(letter?.sender, isNull);
    });

    test('refuses a ready letter, a received one and an unknown id', () async {
      final ready = await seal(const Duration(hours: 1));
      await repository.importLetters([
        LetterRow(
          id: idOf(99),
          body: 'For you',
          scheduledFor: DateTime.utc(2030, 2, 1),
          timezone: 'UTC',
          createdAt: DateTime.utc(2029, 6, 1),
          sender: 'Alessio',
        ),
      ]);
      now = now.add(const Duration(hours: 1));

      expect(await repository.getToGive(ready), isNull);
      expect(await repository.getToGive(idOf(99)), isNull);
      expect(await repository.getToGive(idOf(42)), isNull);
    });
  });

  group('letters that open when chosen', () {
    /// Seals a letter that opens when the user chooses and returns its id.
    Future<String> sealWhenChosen({
      String note = 'Open when you feel sad',
      String? body,
    }) async {
      await repository.createScheduledMessage(
        body: body ?? 'Cheer up',
        scheduledFor: null,
        openWhen: note,
        timezone: 'Europe/Rome',
      );
      return idOf(ids);
    }

    test('are sealed with their note and no time', () async {
      final id = await sealWhenChosen();

      final row = await db.select(db.letters).getSingle();
      expect(row.id, id);
      expect(row.scheduledFor, isNull);
      expect(row.openWhen, 'Open when you feel sad');
    });

    test('stay sealed however much time passes', () async {
      final id = await sealWhenChosen();
      now = now.add(const Duration(days: 365 * 50));

      expect(await repository.getAvailable(id), isNull);
      expect(await repository.listAvailable(), isEmpty);
      expect((await repository.listUpcoming()).single.id, id);
    });

    test(
      'are listed after dated ones, oldest first, with their note',
      () async {
        final first = await sealWhenChosen(note: 'Open when it snows');
        now = now.add(const Duration(minutes: 1));
        final second = await sealWhenChosen();
        final dated = await seal(const Duration(days: 300));

        final upcoming = await repository.listUpcoming();

        expect(upcoming.map((m) => m.id), [dated, first, second]);
        expect(
          upcoming[1],
          ScheduledMessage(
            id: first,
            scheduledFor: null,
            openWhen: 'Open when it snows',
            timezone: 'Europe/Rome',
            createdAt: DateTime.utc(2030, 1, 1, 12).toLocal(),
          ),
        );
      },
    );

    test('open now: ready and new, opening at that moment', () async {
      final id = await sealWhenChosen();
      now = now.add(const Duration(days: 3));

      await repository.openNow(id);

      expect(await repository.listUpcoming(), isEmpty);
      final item = (await repository.listAvailable()).single;
      expect(item.id, id);
      expect(item.isNew, isTrue);
      expect(item.scheduledFor, now.toLocal());
      expect(item.openWhen, 'Open when you feel sad');
      final letter = await repository.getAvailable(id);
      expect(letter?.body, 'Cheer up');
      expect(letter?.openWhen, 'Open when you feel sad');
    });

    test('opening again keeps the first moment', () async {
      final id = await sealWhenChosen();
      await repository.openNow(id);
      final opened = now;
      now = now.add(const Duration(days: 1));

      await repository.openNow(id);

      expect(
        (await repository.getAvailable(id))?.scheduledFor,
        opened.toLocal(),
      );
    });

    test('a dated letter is not opened early', () async {
      final id = await seal(const Duration(days: 1));

      await repository.openNow(id);

      expect(await repository.getAvailable(id), isNull);
    });

    test('can be deleted and given while sealed', () async {
      final given = await sealWhenChosen();
      final deleted = await sealWhenChosen();

      expect((await repository.getToGive(given))?.openWhen, isNotNull);
      await repository.deleteScheduledMessage(deleted);
      expect((await repository.listUpcoming()).map((m) => m.id), [given]);
    });

    test('rejects a note over the length limit', () async {
      await expectLater(
        sealWhenChosen(note: 'x' * (maxOpenWhenLength + 1)),
        throwsA(isA<UnexpectedError>()),
      );
    });

    test('survive export and import, sealed and opened', () async {
      final sealed = await sealWhenChosen();
      final opened = await sealWhenChosen(note: 'Open when it snows');
      await repository.openNow(opened);
      final exported = await repository.exportAll();

      final other = AppDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      final imported = MessagesRepository(other, () => now, () => 'unused');
      await imported.importLetters(
        decodeLetters(encodeLetters(exported, now)),
      );

      expect((await imported.listUpcoming()).single.id, sealed);
      expect(
        (await imported.getAvailable(opened))?.openWhen,
        'Open when it snows',
      );
    });
  });

  group('replies', () {
    final refused = throwsA(
      isA<ValidationError>().having(
        (e) => e.problem,
        'problem',
        ValidationProblem.replyRefused,
      ),
    );

    /// Seals a letter, lets its time come and opens it.
    Future<String> open() async {
      final id = await seal(const Duration(hours: 1));
      now = now.add(const Duration(hours: 1));
      await repository.markOpened(id);
      return id;
    }

    test('are saved with their time, on that letter only', () async {
      final other = await open();
      final id = await open();
      now = now.add(const Duration(days: 700));

      await repository.saveReply(id, 'We made it');

      final reply = (await repository.getAvailable(id))!.reply!;
      expect(reply.text, 'We made it');
      expect(reply.at.isAtSameMomentAs(now), isTrue);
      expect(reply.at.isUtc, isFalse);
      expect((await repository.getAvailable(other))!.reply, isNull);
    });

    test('are refused before the letter is ready', () async {
      final id = await seal(const Duration(hours: 1));

      await expectLater(repository.saveReply(id, 'Hi'), refused);
      expect((await db.select(db.letters).getSingle()).reply, isNull);
    });

    test('are refused before the letter is opened', () async {
      final id = await seal(const Duration(hours: 1));
      now = now.add(const Duration(hours: 1));

      await expectLater(repository.saveReply(id, 'Hi'), refused);
    });

    test('are refused on a received letter and an unknown one', () async {
      final id = await open();
      await db
          .update(db.letters)
          .write(const LettersCompanion(sender: Value('Ada')));

      await expectLater(repository.saveReply(id, 'Hi'), refused);
      await expectLater(repository.saveReply('nope', 'Hi'), refused);
    });

    test('are one per letter and never replaced', () async {
      final id = await open();
      await repository.saveReply(id, 'First');

      await expectLater(repository.saveReply(id, 'Second'), refused);
      expect((await repository.getAvailable(id))!.reply!.text, 'First');
    });

    test('hold up to the limit, in characters', () async {
      final id = await open();

      for (final text in ['', 'x' * (maxReplyLength + 1)]) {
        await expectLater(
          repository.saveReply(id, text),
          throwsA(isA<UnexpectedError>()),
        );
      }
      await repository.saveReply(id, '🧶' * maxReplyLength);
      expect((await repository.getAvailable(id))!.reply, isNotNull);
    });

    test('can be deleted and written again, keeping the letter', () async {
      final id = await open();
      final before = await repository.getAvailable(id);
      await repository.saveReply(id, 'First');

      await repository.deleteReply(id);

      expect(await repository.getAvailable(id), before);
      final row = await db.select(db.letters).getSingle();
      expect(row.repliedAt, equals(null));
      await repository.saveReply(id, 'Second');
      expect((await repository.getAvailable(id))!.reply!.text, 'Second');
    });

    test('survive an export and import', () async {
      final id = await open();
      await repository.saveReply(id, 'We made it');
      final before = await repository.getAvailable(id);
      final file = encodeLetters(await repository.exportAll(), now);
      await repository.deleteOpenedMessage(id);

      expect(await repository.importLetters(decodeLetters(file)), 1);
      expect(await repository.getAvailable(id), before);
    });

    test('are never read by the lists', () async {
      final log = _SelectLog();
      final logged = AppDatabase(NativeDatabase.memory().interceptWith(log));
      addTearDown(logged.close);
      final repository = MessagesRepository(logged, () => now, () => idOf(1));

      await repository.listUpcoming();
      await repository.listAvailable();

      expect(log.selects, hasLength(2));
      for (final sql in log.selects) {
        expect(sql, isNot(anyOf(contains('repl'), contains('*'))));
      }
    });
  });

  group('capsules', () {
    const capsule = (
      id: '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e',
      name: 'Wedding',
    );

    GuestLetter guest(int n) => (
      id: idOf(100 + n),
      body: 'From guest $n',
      sender: 'Guest $n',
      writtenAt: now.subtract(Duration(minutes: 10 - n)),
    );

    Future<void> sealAll({DateTime? at, String? openWhen}) =>
        repository.sealCapsule(
          capsule: capsule,
          letters: [guest(1), guest(2)],
          scheduledFor: at,
          openWhen: openWhen,
          timezone: 'Europe/Rome',
        );

    test('seals every letter with its writer and one opening', () async {
      final at = now.add(const Duration(days: 1));
      await sealAll(at: at);

      final sealed = await repository.listUpcoming();
      expect(sealed.map((m) => m.sender), ['Guest 1', 'Guest 2']);
      expect(sealed.map((m) => m.capsule), [capsule, capsule]);
      expect(sealed.every((m) => m.scheduledFor!.isAtSameMomentAs(at)), isTrue);
      expect(await repository.getToGive(guest(1).id), isNull);
    });

    test('refuses a time in the past and seals nothing', () async {
      await expectLater(
        sealAll(at: now),
        throwsA(
          isA<ValidationError>().having(
            (e) => e.problem,
            'problem',
            ValidationProblem.deliveryInPast,
          ),
        ),
      );
      expect(await repository.letterIds(), isEmpty);
    });

    test('one refused letter seals none', () async {
      await expectLater(
        repository.sealCapsule(
          capsule: capsule,
          letters: [
            guest(1),
            (
              id: idOf(200),
              body: 'Hi',
              sender: 'x' * (maxSenderLength + 1),
              writtenAt: now,
            ),
          ],
          scheduledFor: now.add(const Duration(days: 1)),
          timezone: 'Europe/Rome',
        ),
        throwsA(isA<UnexpectedError>()),
      );
      expect(await repository.letterIds(), isEmpty);
    });

    test('sealing again adds nothing', () async {
      await sealAll(at: now.add(const Duration(days: 1)));
      await sealAll(at: now.add(const Duration(days: 2)));

      expect(await repository.listUpcoming(), hasLength(2));
    });

    test('opens together when chosen, leaving other letters', () async {
      await repository.createScheduledMessage(
        body: 'Mine',
        scheduledFor: null,
        openWhen: 'Someday',
        timezone: 'Europe/Rome',
      );
      await sealAll(openWhen: 'On our anniversary');

      expect(await repository.markCapsuleOpened(capsule.id), 0);
      await repository.openCapsuleNow(capsule.id);

      final ready = await repository.listAvailable();
      expect(ready.map((m) => m.capsule), [capsule, capsule]);
      expect(ready.every((m) => m.isNew), isTrue);
      expect(await repository.listUpcoming(), hasLength(1));

      expect(await repository.markCapsuleOpened(capsule.id), 2);
      expect(await repository.markCapsuleOpened(capsule.id), 0);
      expect(
        (await repository.listAvailable()).any((m) => m.isNew),
        isFalse,
      );
      expect(
        (await repository.getAvailable(guest(1).id))!.capsule,
        capsule,
      );
    });

    test('is deleted whole, but only before it is ready', () async {
      final own = await seal(const Duration(days: 1));
      await sealAll(at: now.add(const Duration(days: 1)));
      await repository.deleteScheduledCapsule(capsule.id);
      expect(await repository.letterIds(), {own});

      await sealAll(at: now.add(const Duration(hours: 1)));
      now = now.add(const Duration(hours: 1));
      await expectLater(
        repository.deleteScheduledCapsule(capsule.id),
        throwsA(isA<ValidationError>()),
      );
      expect(await repository.letterIds(), hasLength(3));
    });

    test('survives an export and import', () async {
      await sealAll(at: now.add(const Duration(days: 1)));
      final file = encodeLetters(await repository.exportAll(), now);
      await repository.deleteScheduledCapsule(capsule.id);

      expect(await repository.importLetters(decodeLetters(file)), 2);
      expect(
        (await repository.listUpcoming()).map((m) => m.capsule),
        [capsule, capsule],
      );
    });
  });
}

/// Keeps the SQL of every select.
class _SelectLog extends QueryInterceptor {
  final selects = <String>[];

  /// The rows they returned.
  final rows = <Map<String, Object?>>[];

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    selects.add(statement);
    final result = await super.runSelect(executor, statement, args);
    rows.addAll(result);
    return result;
  }
}
