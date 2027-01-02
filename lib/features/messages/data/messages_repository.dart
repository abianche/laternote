import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/app_error.dart';
import '../../../core/clock.dart';
import '../../../core/database.dart';
import 'available_message.dart';
import 'capsule.dart';
import 'capsule_draft_repository.dart';
import 'scheduled_message.dart';

part 'messages_repository.g.dart';

/// The only place that touches sealed letters. A letter is ready once its
/// time has passed on the device clock, or, for one sealed to open when the
/// user chooses, once they open it; before that only its metadata is read. Every failure is rethrown as an [AppError].
class MessagesRepository {
  MessagesRepository(this._db, this._now, this._newId);

  final AppDatabase _db;
  final DateTime Function() _now;
  final String Function() _newId;

  $LettersTable get _letters => _db.letters;

  /// How much of a letter's first line [listAvailable] reads, in characters.
  static const _firstLineLength = 200;

  /// Seals a letter, with its [image], [place] and voice message ([audio]) if
  /// any, to open at [scheduledFor], or, when that is null, when the user
  /// chooses, as [openWhen] says. Exactly one of the two is given. Its
  /// content and opening can't be changed afterwards.
  Future<void> createScheduledMessage({
    required String body,
    required DateTime? scheduledFor,
    String? openWhen,
    required String timezone,
    Uint8List? image,
    String? place,
    Uint8List? audio,
  }) => _guard(() async {
    assert((scheduledFor == null) != (openWhen == null));
    final now = _now();
    if (scheduledFor != null && !scheduledFor.isAfter(now)) {
      throw const ValidationError(ValidationProblem.deliveryInPast);
    }
    await _db
        .into(_letters)
        .insert(
          LettersCompanion.insert(
            id: _newId(),
            body: body,
            scheduledFor: Value(scheduledFor),
            openWhen: Value(openWhen),
            timezone: timezone,
            createdAt: now,
            image: Value(image),
            place: Value(place),
            audio: Value(audio),
          ),
        );
  });

  /// Seals [letters] together in [capsule], all to open at [scheduledFor]
  /// or, when that is null, when the user chooses, as [openWhen] says. All or
  /// nothing. Letters already sealed are left as they are, so sealing the
  /// same capsule again adds nothing.
  Future<void> sealCapsule({
    required Capsule capsule,
    required List<GuestLetter> letters,
    required DateTime? scheduledFor,
    String? openWhen,
    required String timezone,
  }) => _guard(() async {
    assert((scheduledFor == null) != (openWhen == null));
    if (scheduledFor != null && !scheduledFor.isAfter(_now())) {
      throw const ValidationError(ValidationProblem.deliveryInPast);
    }
    // A batch runs in one transaction. Only a repeated ID is skipped: "insert
    // or ignore" would also drop a letter that fails a check, unnoticed.
    await _db.batch(
      (b) => b.insertAll(_letters, [
        for (final l in letters)
          LettersCompanion.insert(
            id: l.id,
            body: l.body,
            scheduledFor: Value(scheduledFor),
            openWhen: Value(openWhen),
            timezone: timezone,
            createdAt: l.writtenAt,
            sender: Value(l.sender),
            capsuleId: Value(capsule.id),
            capsuleName: Value(capsule.name),
          ),
      ], onConflict: DoNothing()),
    );
  });

  /// Like [openNow], for every letter of capsule [id] at once.
  Future<void> openCapsuleNow(String id) => _guard(() async {
    await (_db.update(_letters)..where(
          (l) =>
              l.capsuleId.equals(id) &
              l.openWhen.isNotNull() &
              l.scheduledFor.isNull(),
        ))
        .write(LettersCompanion(scheduledFor: Value(_now())));
  });

  /// Deletes every letter of capsule [id] while they are not ready yet;
  /// otherwise nothing is deleted and this throws a [ValidationError].
  Future<void> deleteScheduledCapsule(String id) => _guard(() async {
    final deleted = await (_db.delete(
      _letters,
    )..where((l) => l.capsuleId.equals(id) & _notReady(l))).go();
    if (deleted == 0) {
      throw const ValidationError(ValidationProblem.alreadyOpening);
    }
  });

  /// Records the first time the ready letters of capsule [id] were opened,
  /// all together, and returns how many were new.
  Future<int> markCapsuleOpened(String id) => _guard(
    () =>
        (_db.update(_letters)..where(
              (l) => l.capsuleId.equals(id) & l.openedAt.isNull() & _ready(l),
            ))
            .write(LettersCompanion(openedAt: Value(_now()))),
  );

  /// Makes sealed letter [id], sealed to open when the user chooses, ready
  /// now, so it moves to the Inbox like any letter whose time came. Letters
  /// with a date, and ones already opened this way, are left as they are.
  Future<void> openNow(String id) => _guard(() async {
    await (_db.update(_letters)..where(
          (l) =>
              l.id.equals(id) &
              l.openWhen.isNotNull() &
              l.scheduledFor.isNull(),
        ))
        .write(LettersCompanion(scheduledFor: Value(_now())));
  });

  /// Deletes letter [id] while it is not ready yet; otherwise nothing is
  /// deleted and this throws a [ValidationError].
  Future<void> deleteScheduledMessage(String id) => _guard(() async {
    final deleted = await (_db.delete(
      _letters,
    )..where((l) => l.id.equals(id) & _notReady(l))).go();
    if (deleted == 0) {
      throw const ValidationError(ValidationProblem.alreadyOpening);
    }
  });

  /// Deletes ready letter [id] with everything in its row, once it has been
  /// opened; otherwise nothing is deleted and this throws a
  /// [ValidationError].
  Future<void> deleteOpenedMessage(String id) => _guard(() async {
    final deleted =
        await (_db.delete(_letters)..where(
              (l) => l.id.equals(id) & _ready(l) & l.openedAt.isNotNull(),
            ))
            .go();
    if (deleted == 0) {
      throw const ValidationError(ValidationProblem.notOpenedYet);
    }
  });

  /// Saves [text] as the reply to letter [id], one of the user's own that is
  /// ready, was opened and has no reply yet; otherwise nothing is saved and
  /// this throws a [ValidationError]. It can't be changed afterwards, only
  /// deleted.
  Future<void> saveReply(String id, String text) => _guard(() async {
    final now = _now();
    final saved =
        await (_db.update(_letters)..where(
              (l) =>
                  l.id.equals(id) &
                  _ready(l) &
                  l.openedAt.isNotNull() &
                  l.sender.isNull() &
                  l.reply.isNull(),
            ))
            .write(
              LettersCompanion(reply: Value(text), repliedAt: Value(now)),
            );
    if (saved == 0) {
      throw const ValidationError(ValidationProblem.replyRefused);
    }
  });

  /// Deletes the reply to letter [id], if any, and leaves the letter as it
  /// is; it can then be replied to again.
  Future<void> deleteReply(String id) => _guard(() async {
    await (_db.update(_letters)..where((l) => l.id.equals(id))).write(
      const LettersCompanion(reply: Value(null), repliedAt: Value(null)),
    );
  });

  /// Letters not ready yet, soonest first, then those that open when the
  /// user chooses, oldest first. Metadata and the "open when…" note only.
  Future<List<ScheduledMessage>> listUpcoming() => _guard(() async {
    final l = _letters;
    final query = _db.selectOnly(l)
      ..addColumns([
        l.id,
        l.scheduledFor,
        l.openWhen,
        l.timezone,
        l.createdAt,
        l.sender,
        l.capsuleId,
        l.capsuleName,
      ])
      ..where(_notReady(l))
      ..orderBy([
        OrderingTerm(
          expression: l.scheduledFor,
          nulls: NullsOrder.last,
        ),
        OrderingTerm.asc(l.createdAt),
      ]);
    final rows = await query.get();
    return [
      for (final row in rows)
        ScheduledMessage(
          id: row.read(l.id)!,
          scheduledFor: row.read(l.scheduledFor)?.toLocal(),
          openWhen: row.read(l.openWhen),
          timezone: row.read(l.timezone)!,
          createdAt: row.read(l.createdAt)!.toLocal(),
          sender: row.read(l.sender),
          capsule: _capsule(row.read(l.capsuleId), row.read(l.capsuleName)),
        ),
    ];
  });

  /// Ready letters, newest first. Metadata only, plus what [InboxItem] tells
  /// of opened ones; an image or a voice message is never read.
  Future<List<InboxItem>> listAvailable() => _guard(() async {
    final l = _letters;
    // Null for a new letter, whose content stays unknown until it is read.
    Expression<T> ifOpened<T extends Object>(Expression<T> content) =>
        CaseWhenExpression(
          cases: [CaseWhen(l.openedAt.isNotNull(), then: content)],
        );
    // SQLite reads a whole blob to compare it with null, but not to tell its
    // length.
    Expression<int> size(Expression<Uint8List> blob) =>
        ifOpened(FunctionCallExpression('length', [blob]));
    final place = ifOpened(l.place);
    final start = ifOpened(
      FunctionCallExpression<String>('substr', [
        FunctionCallExpression<String>('ltrim', [
          l.body,
          const Constant(' \t\r\n'),
        ]),
        const Constant(1),
        const Constant(_firstLineLength),
      ]),
    );
    final imageSize = size(l.image);
    final audioSize = size(l.audio);
    final query = _db.selectOnly(l)
      ..addColumns([
        l.id,
        l.createdAt,
        l.scheduledFor,
        l.openedAt,
        place,
        start,
        imageSize,
        audioSize,
        l.sender,
        l.openWhen,
        l.capsuleId,
        l.capsuleName,
      ])
      ..where(_ready(l))
      ..orderBy([OrderingTerm.desc(l.scheduledFor)]);
    final rows = await query.get();
    return [
      for (final row in rows)
        InboxItem(
          id: row.read(l.id)!,
          createdAt: row.read(l.createdAt)!.toLocal(),
          scheduledFor: row.read(l.scheduledFor)!.toLocal(),
          openedAt: row.read(l.openedAt)?.toLocal(),
          place: row.read(place),
          firstLine: _firstLine(row.read(start)),
          hasImage: row.read(imageSize) != null,
          hasAudio: row.read(audioSize) != null,
          sender: row.read(l.sender),
          openWhen: row.read(l.openWhen),
          capsule: _capsule(row.read(l.capsuleId), row.read(l.capsuleName)),
        ),
    ];
  });

  /// The first line of [text], or null if it has none.
  static String? _firstLine(String? text) {
    final line = text?.trimLeft().split(RegExp(r'[\r\n]')).first.trimRight();
    return line == null || line.isEmpty ? null : line;
  }

  /// Ready letter [id] with its content, or null if it doesn't exist or
  /// isn't ready yet.
  Future<AvailableMessage?> getAvailable(String id) => _guard(() async {
    final row = await (_db.select(
      _letters,
    )..where((l) => l.id.equals(id) & _ready(l))).getSingleOrNull();
    if (row == null) return null;
    return AvailableMessage(
      id: row.id,
      body: row.body,
      // Ready letters always have one.
      scheduledFor: row.scheduledFor!.toLocal(),
      openWhen: row.openWhen,
      timezone: row.timezone,
      createdAt: row.createdAt.toLocal(),
      openedAt: row.openedAt?.toLocal(),
      image: row.image,
      place: row.place,
      audio: row.audio,
      sender: row.sender,
      capsule: _capsule(row.capsuleId, row.capsuleName),
      reply: switch (row.reply) {
        null => null,
        // Saved together.
        final text => (text: text, at: row.repliedAt!.toLocal()),
      },
    );
  });

  /// The user's own sealed letter [id] with its content, to give it to
  /// someone, or null if it doesn't exist, is ready or was received.
  Future<LetterRow?> getToGive(String id) => _guard(
    () =>
        (_db.select(_letters)..where(
              (l) => l.id.equals(id) & _notReady(l) & l.sender.isNull(),
            ))
            .getSingleOrNull(),
  );

  /// Whether letter [id] has an image or a voice message, without reading
  /// them.
  Future<bool> hasAttachment(String id) => _guard(() async {
    final query = _db.selectOnly(_letters)
      ..addColumns([_letters.id])
      ..where(
        _letters.id.equals(id) &
            (_letters.image.isNotNull() | _letters.audio.isNotNull()),
      );
    return await query.getSingleOrNull() != null;
  });

  /// Records the first time ready letter [id] was opened. Repeats and
  /// letters that aren't ready are ignored.
  Future<void> markOpened(String id) => _guard(() async {
    await (_db.update(_letters)..where(
          (l) => l.id.equals(id) & l.openedAt.isNull() & _ready(l),
        ))
        .write(LettersCompanion(openedAt: Value(_now())));
  });

  /// Every letter with its content, oldest first, for export.
  Future<List<LetterRow>> exportAll() => _guard(
    () => (_db.select(
      _letters,
    )..orderBy([(l) => OrderingTerm.asc(l.createdAt)])).get(),
  );

  /// The ID of every letter.
  Future<Set<String>> letterIds() => _guard(() async {
    final query = _db.selectOnly(_letters)..addColumns([_letters.id]);
    return {for (final row in await query.get()) row.read(_letters.id)!};
  });

  /// Adds [letters] whose ID isn't stored yet and returns how many were
  /// added. All or nothing: a failure adds none.
  Future<int> importLetters(List<LetterRow> letters) => _guard(
    () => _db.transaction(() async {
      final before = await _count();
      await _db.batch(
        (b) => b.insertAll(_letters, letters, mode: InsertMode.insertOrIgnore),
      );
      return await _count() - before;
    }),
  );

  /// Deletes every letter, ready or not, and returns their IDs. All or
  /// nothing: a failure deletes none.
  Future<Set<String>> deleteAll() => _guard(
    () => _db.transaction(() async {
      final ids = await letterIds();
      await _db.delete(_letters).go();
      return ids;
    }),
  );

  Future<int> _count() =>
      (_db.selectOnly(_letters)..addColumns([_letters.id.count()]))
          .map((row) => row.read(_letters.id.count())!)
          .getSingle();

  Capsule? _capsule(String? id, String? name) =>
      id == null ? null : (id: id, name: name!);

  Expression<bool> _ready($LettersTable l) =>
      l.scheduledFor.isSmallerOrEqualValue(_now());

  /// Waiting for its time, or for the user to choose to open it.
  Expression<bool> _notReady($LettersTable l) =>
      l.scheduledFor.isNull() | l.scheduledFor.isBiggerThanValue(_now());

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AppError {
      rethrow;
    } on Exception {
      // drift and sqlite3 failures; the app has no other storage errors.
      throw const UnexpectedError();
    }
  }
}

@Riverpod(keepAlive: true)
MessagesRepository messagesRepository(Ref ref) => MessagesRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
  const Uuid().v4,
);
