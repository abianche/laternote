import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'limits.dart';

import 'database.steps.dart';

part 'database.g.dart';

/// Sealed letters. A letter is ready once [scheduledFor] has passed on the
/// device clock; there is no stored status. A letter sealed to open when the
/// user chooses has an [openWhen] note and no [scheduledFor] until it is
/// opened, which sets it to that moment.
@DataClassName('LetterRow')
class Letters extends Table {
  TextColumn get id => text()();
  TextColumn get body => text().check(
    body.length.isBetweenValues(1, maxMessageLength),
  )();

  /// Opening instant. drift stores it as a Unix timestamp, so it is UTC.
  /// Null while a letter with an [openWhen] note is still sealed.
  DateTimeColumn get scheduledFor => dateTime().nullable()();

  /// IANA zone on the device when the letter was written.
  TextColumn get timezone => text()();
  DateTimeColumn get createdAt => dateTime()();

  /// First time the letter was read; null while it's new.
  DateTimeColumn get openedAt => dateTime().nullable()();

  /// The one image attached when composing, encoded (e.g. JPEG); null when
  /// there is none. At most [maxImageBytes].
  BlobColumn get image => blob().nullable()();

  /// Where the letter was written, in the writer's words; null when not
  /// given. Never blank.
  TextColumn get place => text()
      .check(place.length.isBetweenValues(1, maxPlaceLength))
      .nullable()();

  /// The voice message recorded when composing, as AAC in an MP4 container
  /// (m4a); null when there is none. At most [maxAudioBytes].
  BlobColumn get audio => blob().nullable()();

  /// Who gave the letter, in their words, for a letter received from someone
  /// else, or wrote it, for one in a capsule; null for the user's own letters.
  /// Never blank.
  TextColumn get sender => text()
      .check(sender.length.isBetweenValues(1, maxSenderLength))
      .nullable()();

  /// When to open it, in the writer's words (e.g. "Open when you feel sad"),
  /// for a letter sealed to open when the user chooses; null for one sealed
  /// until a date. Never blank.
  TextColumn get openWhen => text()
      .check(openWhen.length.isBetweenValues(1, maxOpenWhenLength))
      .nullable()();

  /// The guest-book capsule it was sealed in, a UUID shared by the capsule's
  /// letters, which open together; null for a letter of its own. Set exactly
  /// when [capsuleName] is.
  TextColumn get capsuleId => text().nullable()();

  /// The capsule's name, the same on all its letters. Never blank.
  TextColumn get capsuleName => text()
      .check(capsuleName.length.isBetweenValues(1, maxCapsuleNameLength))
      .nullable()();

  /// What the reader wrote back to their past self after opening one of
  /// their own letters; null when they haven't. Never blank. Set exactly when
  /// [repliedAt] is.
  TextColumn get reply => text()
      .check(reply.length.isBetweenValues(1, maxReplyLength))
      .nullable()();

  /// When [reply] was saved.
  DateTimeColumn get repliedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [Letters])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: stepByStep(
      from1To2: (m, schema) async {
        await m.addColumn(schema.letters, schema.letters.image);
      },
      from2To3: (m, schema) async {
        await m.addColumn(schema.letters, schema.letters.place);
      },
      from3To4: (m, schema) async {
        await m.addColumn(schema.letters, schema.letters.audio);
      },
      from4To5: (m, schema) async {
        await m.addColumn(schema.letters, schema.letters.sender);
      },
      from5To6: (m, schema) async {
        // SQLite can't drop NOT NULL in place, so the table is rebuilt.
        await m.alterTable(
          TableMigration(
            schema.letters,
            newColumns: [schema.letters.openWhen],
          ),
        );
      },
      from6To7: (m, schema) async {
        await m.addColumn(schema.letters, schema.letters.capsuleId);
        await m.addColumn(schema.letters, schema.letters.capsuleName);
      },
      from7To8: (m, schema) async {
        await m.addColumn(schema.letters, schema.letters.reply);
        await m.addColumn(schema.letters, schema.letters.repliedAt);
      },
    ),
  );
}

/// The letters database in the app's documents directory, which iOS
/// includes in device backups and Android only in transfers to a new device.
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final db = AppDatabase(driftDatabase(name: 'laternote'));
  ref.onDispose(db.close);
  return db;
}
