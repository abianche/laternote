// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:laternote/core/database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;
import 'generated/schema_v6.dart' as v6;
import 'generated/schema_v7.dart' as v7;
import 'generated/schema_v8.dart' as v8;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  final image = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);
  const v1Letters = <v1.LettersData>[
    v1.LettersData(
      id: 'read',
      body: 'Dear me',
      scheduledFor: 1893456000,
      timezone: 'Europe/Rome',
      createdAt: 1861920000,
      openedAt: 1893459600,
    ),
    v1.LettersData(
      id: 'sealed',
      body: 'Not yet',
      scheduledFor: 1924992000,
      timezone: 'UTC',
      createdAt: 1861920000,
    ),
  ];
  final v2Letters = <v2.LettersData>[
    for (final l in v1Letters)
      v2.LettersData(
        id: l.id,
        body: l.body,
        scheduledFor: l.scheduledFor,
        timezone: l.timezone,
        createdAt: l.createdAt,
        openedAt: l.openedAt,
      ),
    v2.LettersData(
      id: 'pictured',
      body: 'Look',
      scheduledFor: 1924992000,
      timezone: 'UTC',
      createdAt: 1861920000,
      image: image,
    ),
  ];

  test('letters survive the migration from v1 to v2, with no image', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.letters, v1Letters);
      },
      validateItems: (newDb) async {
        expect(
          await newDb.select(newDb.letters).get(),
          v2Letters.take(v1Letters.length),
        );
      },
    );
  });

  test('letters survive the migration from v1 to v3, with no place', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 3,
      createOld: v1.DatabaseAtV1.new,
      createNew: v3.DatabaseAtV3.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.letters, v1Letters);
      },
      validateItems: (newDb) async {
        expect(await newDb.select(newDb.letters).get(), [
          for (final l in v1Letters)
            v3.LettersData(
              id: l.id,
              body: l.body,
              scheduledFor: l.scheduledFor,
              timezone: l.timezone,
              createdAt: l.createdAt,
              openedAt: l.openedAt,
            ),
        ]);
      },
    );
  });

  test(
    'letters survive the migration from v2 to v3 with their images and no '
    'place',
    () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 2,
        newVersion: 3,
        createOld: v2.DatabaseAtV2.new,
        createNew: v3.DatabaseAtV3.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) {
          batch.insertAll(oldDb.letters, v2Letters);
        },
        validateItems: (newDb) async {
          expect(await newDb.select(newDb.letters).get(), [
            for (final l in v2Letters)
              v3.LettersData(
                id: l.id,
                body: l.body,
                scheduledFor: l.scheduledFor,
                timezone: l.timezone,
                createdAt: l.createdAt,
                openedAt: l.openedAt,
                image: l.image,
              ),
          ]);
        },
      );
    },
  );

  final v3Letters = <v3.LettersData>[
    for (final l in v2Letters)
      v3.LettersData(
        id: l.id,
        body: l.body,
        scheduledFor: l.scheduledFor,
        timezone: l.timezone,
        createdAt: l.createdAt,
        openedAt: l.openedAt,
        image: l.image,
      ),
    const v3.LettersData(
      id: 'placed',
      body: 'From here',
      scheduledFor: 1924992000,
      timezone: 'UTC',
      createdAt: 1861920000,
      place: 'Turin',
    ),
  ];

  /// The first [count] of [v3Letters] as v4 rows, with no audio.
  List<v4.LettersData> v4Letters(int count) => [
    for (final l in v3Letters.take(count))
      v4.LettersData(
        id: l.id,
        body: l.body,
        scheduledFor: l.scheduledFor,
        timezone: l.timezone,
        createdAt: l.createdAt,
        openedAt: l.openedAt,
        image: l.image,
        place: l.place,
      ),
  ];

  test('letters survive the migration from v1 to v4, with no audio', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 4,
      createOld: v1.DatabaseAtV1.new,
      createNew: v4.DatabaseAtV4.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) => batch.insertAll(oldDb.letters, v1Letters),
      validateItems: (newDb) async => expect(
        await newDb.select(newDb.letters).get(),
        v4Letters(v1Letters.length),
      ),
    );
  });

  test('letters survive the migration from v2 to v4, with no audio', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 2,
      newVersion: 4,
      createOld: v2.DatabaseAtV2.new,
      createNew: v4.DatabaseAtV4.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) => batch.insertAll(oldDb.letters, v2Letters),
      validateItems: (newDb) async => expect(
        await newDb.select(newDb.letters).get(),
        v4Letters(v2Letters.length),
      ),
    );
  });

  test('letters survive the migration from v3 to v4, with no audio', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 3,
      newVersion: 4,
      createOld: v3.DatabaseAtV3.new,
      createNew: v4.DatabaseAtV4.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) => batch.insertAll(oldDb.letters, v3Letters),
      validateItems: (newDb) async => expect(
        await newDb.select(newDb.letters).get(),
        v4Letters(v3Letters.length),
      ),
    );
  });

  final v4All = <v4.LettersData>[
    ...v4Letters(v3Letters.length),
    v4.LettersData(
      id: 'spoken',
      body: 'Listen',
      scheduledFor: 1924992000,
      timezone: 'UTC',
      createdAt: 1861920000,
      audio: Uint8List.fromList([0, 0, 0, 24]),
    ),
  ];

  /// The first [count] of [v4All] as v5 rows: the user's own, with no sender.
  List<v5.LettersData> v5Letters(int count) => [
    for (final l in v4All.take(count))
      v5.LettersData(
        id: l.id,
        body: l.body,
        scheduledFor: l.scheduledFor,
        timezone: l.timezone,
        createdAt: l.createdAt,
        openedAt: l.openedAt,
        image: l.image,
        place: l.place,
        audio: l.audio,
      ),
  ];

  test(
    'letters survive the migration from v1 to v5 as the user\'s own',
    () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 1,
        newVersion: 5,
        createOld: v1.DatabaseAtV1.new,
        createNew: v5.DatabaseAtV5.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) =>
            batch.insertAll(oldDb.letters, v1Letters),
        validateItems: (newDb) async => expect(
          await newDb.select(newDb.letters).get(),
          v5Letters(v1Letters.length),
        ),
      );
    },
  );

  test(
    'letters survive the migration from v2 to v5 as the user\'s own',
    () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 2,
        newVersion: 5,
        createOld: v2.DatabaseAtV2.new,
        createNew: v5.DatabaseAtV5.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) =>
            batch.insertAll(oldDb.letters, v2Letters),
        validateItems: (newDb) async => expect(
          await newDb.select(newDb.letters).get(),
          v5Letters(v2Letters.length),
        ),
      );
    },
  );

  test(
    'letters survive the migration from v3 to v5 as the user\'s own',
    () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 3,
        newVersion: 5,
        createOld: v3.DatabaseAtV3.new,
        createNew: v5.DatabaseAtV5.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) =>
            batch.insertAll(oldDb.letters, v3Letters),
        validateItems: (newDb) async => expect(
          await newDb.select(newDb.letters).get(),
          v5Letters(v3Letters.length),
        ),
      );
    },
  );

  test(
    'letters survive the migration from v4 to v5 as the user\'s own',
    () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 4,
        newVersion: 5,
        createOld: v4.DatabaseAtV4.new,
        createNew: v5.DatabaseAtV5.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) => batch.insertAll(oldDb.letters, v4All),
        validateItems: (newDb) async => expect(
          await newDb.select(newDb.letters).get(),
          v5Letters(v4All.length),
        ),
      );
    },
  );

  final v5All = <v5.LettersData>[
    ...v5Letters(v4All.length),
    const v5.LettersData(
      id: 'given',
      body: 'For you',
      scheduledFor: 1924992000,
      timezone: 'UTC',
      createdAt: 1861920000,
      sender: 'Alessio',
    ),
  ];

  /// The first [count] of [v5All] as v6 rows: all with a date, so with no
  /// "open when…" note.
  List<v6.LettersData> v6Letters(int count) => [
    for (final l in v5All.take(count))
      v6.LettersData(
        id: l.id,
        body: l.body,
        scheduledFor: l.scheduledFor,
        timezone: l.timezone,
        createdAt: l.createdAt,
        openedAt: l.openedAt,
        image: l.image,
        place: l.place,
        audio: l.audio,
        sender: l.sender,
      ),
  ];

  /// Checks that the first [count] rows survive from [version] to v6,
  /// inserted in a database made by [create] with [insert].
  void survivesToV6<DB extends GeneratedDatabase>(
    int version,
    DB Function(QueryExecutor) create,
    void Function(Batch batch, DB db) insert,
    int count,
  ) {
    test(
      'letters survive the migration from v$version to v6 with their dates',
      () async {
        await verifier.testWithDataIntegrity(
          oldVersion: version,
          newVersion: 6,
          createOld: create,
          createNew: v6.DatabaseAtV6.new,
          openTestedDatabase: AppDatabase.new,
          createItems: insert,
          validateItems: (newDb) async => expect(
            await newDb.select(newDb.letters).get(),
            v6Letters(count),
          ),
        );
      },
    );
  }

  survivesToV6(
    1,
    v1.DatabaseAtV1.new,
    (b, db) => b.insertAll(db.letters, v1Letters),
    v1Letters.length,
  );
  survivesToV6(
    2,
    v2.DatabaseAtV2.new,
    (b, db) => b.insertAll(db.letters, v2Letters),
    v2Letters.length,
  );
  survivesToV6(
    3,
    v3.DatabaseAtV3.new,
    (b, db) => b.insertAll(db.letters, v3Letters),
    v3Letters.length,
  );
  survivesToV6(
    4,
    v4.DatabaseAtV4.new,
    (b, db) => b.insertAll(db.letters, v4All),
    v4All.length,
  );
  survivesToV6(
    5,
    v5.DatabaseAtV5.new,
    (b, db) => b.insertAll(db.letters, v5All),
    v5All.length,
  );

  test('a letter can be sealed with no date after the migration', () async {
    final schema = await verifier.schemaAt(5);
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 8);
    await db
        .into(db.letters)
        .insert(
          LettersCompanion.insert(
            id: 'chosen',
            body: 'For a sad day',
            openWhen: const Value('Open when you feel sad'),
            timezone: 'UTC',
            createdAt: DateTime.utc(2029),
          ),
        );

    final row = await db.select(db.letters).getSingle();
    expect(row.scheduledFor, equals(null));
    expect(row.openWhen, 'Open when you feel sad');
    await db.close();
  });

  final v6All = <v6.LettersData>[
    ...v6Letters(v5All.length),
    const v6.LettersData(
      id: 'chosen',
      body: 'For a sad day',
      openWhen: 'Open when you feel sad',
      timezone: 'UTC',
      createdAt: 1861920000,
    ),
  ];

  /// Checks that the first [count] rows of [v6All] survive from [version] to
  /// v7, in no capsule.
  void survivesToV7<DB extends GeneratedDatabase>(
    int version,
    DB Function(QueryExecutor) create,
    void Function(Batch batch, DB db) insert,
    int count,
  ) {
    test('letters survive the migration from v$version to v7', () async {
      await verifier.testWithDataIntegrity(
        oldVersion: version,
        newVersion: 7,
        createOld: create,
        createNew: v7.DatabaseAtV7.new,
        openTestedDatabase: AppDatabase.new,
        createItems: insert,
        validateItems: (newDb) async =>
            expect(await newDb.select(newDb.letters).get(), [
              for (final l in v6All.take(count))
                v7.LettersData(
                  id: l.id,
                  body: l.body,
                  scheduledFor: l.scheduledFor,
                  timezone: l.timezone,
                  createdAt: l.createdAt,
                  openedAt: l.openedAt,
                  image: l.image,
                  place: l.place,
                  audio: l.audio,
                  sender: l.sender,
                  openWhen: l.openWhen,
                ),
            ]),
      );
    });
  }

  survivesToV7(
    1,
    v1.DatabaseAtV1.new,
    (b, db) => b.insertAll(db.letters, v1Letters),
    v1Letters.length,
  );
  survivesToV7(
    2,
    v2.DatabaseAtV2.new,
    (b, db) => b.insertAll(db.letters, v2Letters),
    v2Letters.length,
  );
  survivesToV7(
    3,
    v3.DatabaseAtV3.new,
    (b, db) => b.insertAll(db.letters, v3Letters),
    v3Letters.length,
  );
  survivesToV7(
    4,
    v4.DatabaseAtV4.new,
    (b, db) => b.insertAll(db.letters, v4All),
    v4All.length,
  );
  survivesToV7(
    5,
    v5.DatabaseAtV5.new,
    (b, db) => b.insertAll(db.letters, v5All),
    v5All.length,
  );
  survivesToV7(
    6,
    v6.DatabaseAtV6.new,
    (b, db) => b.insertAll(db.letters, v6All),
    v6All.length,
  );

  final v7All = <v7.LettersData>[
    for (final l in v6All)
      v7.LettersData(
        id: l.id,
        body: l.body,
        scheduledFor: l.scheduledFor,
        timezone: l.timezone,
        createdAt: l.createdAt,
        openedAt: l.openedAt,
        image: l.image,
        place: l.place,
        audio: l.audio,
        sender: l.sender,
        openWhen: l.openWhen,
      ),
    const v7.LettersData(
      id: 'guest',
      body: 'Congratulations',
      scheduledFor: 1924992000,
      timezone: 'UTC',
      createdAt: 1861920000,
      sender: 'Ada',
      capsuleId: 'capsule',
      capsuleName: 'Wedding',
    ),
  ];

  /// Checks that the first [count] rows of [v7All] survive from [version] to
  /// v8, with no reply.
  void survivesToV8<DB extends GeneratedDatabase>(
    int version,
    DB Function(QueryExecutor) create,
    void Function(Batch batch, DB db) insert,
    int count,
  ) {
    test('letters survive the migration from v$version to v8', () async {
      await verifier.testWithDataIntegrity(
        oldVersion: version,
        newVersion: 8,
        createOld: create,
        createNew: v8.DatabaseAtV8.new,
        openTestedDatabase: AppDatabase.new,
        createItems: insert,
        validateItems: (newDb) async =>
            expect(await newDb.select(newDb.letters).get(), [
              for (final l in v7All.take(count))
                v8.LettersData(
                  id: l.id,
                  body: l.body,
                  scheduledFor: l.scheduledFor,
                  timezone: l.timezone,
                  createdAt: l.createdAt,
                  openedAt: l.openedAt,
                  image: l.image,
                  place: l.place,
                  audio: l.audio,
                  sender: l.sender,
                  openWhen: l.openWhen,
                  capsuleId: l.capsuleId,
                  capsuleName: l.capsuleName,
                ),
            ]),
      );
    });
  }

  survivesToV8(
    1,
    v1.DatabaseAtV1.new,
    (b, db) => b.insertAll(db.letters, v1Letters),
    v1Letters.length,
  );
  survivesToV8(
    2,
    v2.DatabaseAtV2.new,
    (b, db) => b.insertAll(db.letters, v2Letters),
    v2Letters.length,
  );
  survivesToV8(
    3,
    v3.DatabaseAtV3.new,
    (b, db) => b.insertAll(db.letters, v3Letters),
    v3Letters.length,
  );
  survivesToV8(
    4,
    v4.DatabaseAtV4.new,
    (b, db) => b.insertAll(db.letters, v4All),
    v4All.length,
  );
  survivesToV8(
    5,
    v5.DatabaseAtV5.new,
    (b, db) => b.insertAll(db.letters, v5All),
    v5All.length,
  );
  survivesToV8(
    6,
    v6.DatabaseAtV6.new,
    (b, db) => b.insertAll(db.letters, v6All),
    v6All.length,
  );
  survivesToV8(
    7,
    v7.DatabaseAtV7.new,
    (b, db) => b.insertAll(db.letters, v7All),
    v7All.length,
  );
}
