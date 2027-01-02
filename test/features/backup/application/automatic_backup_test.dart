import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/features/backup/application/automatic_backup.dart';
import 'package:laternote/features/backup/data/backup_folder_repository.dart';
import 'package:laternote/features/messages/application/compose_controllers.dart';
import 'package:laternote/features/messages/application/delete_message_controller.dart';
import 'package:laternote/features/messages/application/delete_opened_message_controller.dart';
import 'package:laternote/features/messages/application/development_letters.dart';
import 'package:laternote/features/messages/application/inbox.dart';
import 'package:laternote/features/messages/application/letter_transfer.dart';
import 'package:laternote/features/messages/application/message_draft.dart';
import 'package:laternote/features/messages/application/open_now_controller.dart';
import 'package:laternote/features/messages/application/receive_letter.dart';
import 'package:laternote/features/messages/application/reply_controller.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/data/draft_repository.dart';
import 'package:laternote/features/messages/data/letter_file_repository.dart';
import 'package:laternote/features/messages/data/letters_file.dart';
import 'package:laternote/features/messages/data/sample_attachments_repository.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';

import '../../messages/fake_draft_repository.dart';
import '../../messages/fake_letter_file_repository.dart';
import '../../messages/sample_attachments.dart';
import '../../notifications/fake_local_notifications_repository.dart';
import '../fake_backup_encoder.dart';
import '../fake_backup_folder_host.dart';

final now = DateTime.utc(2030, 1, 1, 12);

const sealed = '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e';
const whenChosen = '5c9d8e7f-1a2b-4c3d-8e4f-5a6b7c8d9e0f';
const ready = '7a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d';
const read = '9f8e7d6c-5b4a-4c3d-9e2f-1a0b9c8d7e6f';
const other = '1d2c3b4a-5f6e-4d7c-8b9a-0f1e2d3c4b5a';

LetterRow letter(
  String id, {
  Duration? opensIn = const Duration(days: 1),
  bool opened = false,
}) => LetterRow(
  id: id,
  body: 'Body of $id',
  scheduledFor: opensIn == null ? null : now.add(opensIn),
  openWhen: opensIn == null ? 'You feel sad' : null,
  timezone: 'Europe/Rome',
  createdAt: DateTime.utc(2029, 6, 1),
  openedAt: opened ? now : null,
);

// Widget tests only for their clock, which can skip the delay.
void main() {
  late AppDatabase db;
  late FakeBackupFolderHost host;
  late FakeLetterFileRepository files;
  late ProviderContainer container;

  ProviderContainer start() {
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        backupFolderRepositoryProvider.overrideWithValue(
          BackupFolderRepository(host, const FlutterSecureStorage()),
        ),
        backupEncoderProvider.overrideWithValue(const FakeBackupEncoder()),
        clockProvider.overrideWithValue(() => now),
        deviceTimezoneProvider.overrideWithValue(
          const AsyncData('Europe/Rome'),
        ),
        draftRepositoryProvider.overrideWithValue(FakeDraftRepository()),
        letterFileRepositoryProvider.overrideWithValue(files),
        sampleAttachmentsRepositoryProvider.overrideWithValue(
          FakeSampleAttachmentsRepository(),
        ),
        localNotificationsRepositoryProvider.overrideWithValue(
          FakeLocalNotificationsRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);
    container
      ..listen(automaticBackupProvider, (_, _) {})
      ..listen(sealMessageControllerProvider, (_, _) {})
      ..listen(composeDraftProvider, (_, _) {});
    return container;
  }

  /// Sets up in the test itself, so everything runs on the test's clock.
  void backupTest(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        FlutterSecureStorage.setMockInitialValues({
          'backup_folder_access': 'a',
          'backup_folder_name': 'Laternote',
        });
        db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        await db.batch(
          (b) => b.insertAll(db.letters, [
            letter(sealed),
            letter(whenChosen, opensIn: null),
            letter(ready, opensIn: const Duration(days: -1)),
            letter(read, opensIn: const Duration(days: -2), opened: true),
          ]),
        );
        host = FakeBackupFolderHost();
        files = FakeLetterFileRepository();
        container = start();
        await body(tester);
      });

  AutomaticBackup backup() => container.read(automaticBackupProvider.notifier);
  BackupStatus status() => container.read(automaticBackupProvider).requireValue;
  BackupFailure? notice() => container.read(backupFailureNoticeProvider);
  Map<String, LetterRow> backedUp() => {
    for (final l in decodeLetters(
      host.folder('a')[BackupFolderRepository.fileName]!,
    ))
      l.id: l,
  };
  Future<void> seal(String body) => container
      .read(sealMessageControllerProvider.notifier)
      .seal(
        MessageDraft(body: body, deliverAt: now.add(const Duration(hours: 1))),
      );
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(backupDelay);
    await tester.pump();
  }

  backupTest('sealing writes one backup with the new letter', (tester) async {
    await seal('Brand new');
    await tester.pump();
    expect(host.writes, 0);

    await settle(tester);

    expect(host.writes, 1);
    expect(backedUp().values.map((l) => l.body), contains('Brand new'));
    expect(status().lastSuccess, now);
    expect(status().problem, isNull);
    expect(status().pending, isFalse);
  });

  backupTest('sealing with a failing folder still seals', (tester) async {
    host.failEveryWrite = 'no_space';

    await seal('Brand new');
    await settle(tester);

    expect(container.read(sealMessageControllerProvider).value, isNotNull);
    final stored = await db.select(db.letters).get();
    expect(stored.map((l) => l.body), contains('Brand new'));
    expect(status().problem, BackupProblem.noSpace);
    expect(status().pending, isTrue);
  });

  backupTest('adding sample letters backs them up', (tester) async {
    await container.read(developmentLettersProvider.notifier).addSamples();
    await settle(tester);

    expect(host.writes, 1);
    final stored = await db.select(db.letters).get();
    expect(stored.length, greaterThan(4));
    expect(backedUp().keys, unorderedEquals(stored.map((l) => l.id)));
  });

  backupTest('deleting all letters backs up none', (tester) async {
    await container.read(developmentLettersProvider.notifier).deleteAll();
    await settle(tester);

    expect(host.writes, 1);
    expect(backedUp(), isEmpty);
  });

  backupTest('several changes in a row lead to one write', (tester) async {
    for (var i = 0; i < 5; i++) {
      await db
          .into(db.letters)
          .insert(
            letter('1d2c3b4a-5f6e-4d7c-8b9a-0f1e2d3c4b5$i'),
          );
      backup().lettersChanged();
      await tester.pump(backupDelay ~/ 2);
    }
    expect(host.writes, 0);

    await settle(tester);
    await tester.pump(backupDelay * 2);

    expect(host.writes, 1);
    expect(backedUp(), hasLength(9));
  });

  backupTest('a change made while a backup is written gets its own', (
    tester,
  ) async {
    host.writeGate = Completer();
    backup().lettersChanged();
    await settle(tester);
    expect(host.writes, 1);

    await db.into(db.letters).insert(letter(other));
    backup().lettersChanged();
    await tester.pump();
    host.writeGate!.complete();
    await tester.pump();
    expect(status().pending, isTrue);
    await settle(tester);

    expect(host.writes, 2);
    expect(backedUp(), contains(other));
    expect(status().pending, isFalse);
  });

  final changes = <(String, Future<void> Function(), void Function())>[
    (
      'importing',
      () {
        files.toPick = encodeLetters([letter(other)], now);
        return container.read(letterTransferProvider.notifier).import();
      },
      () => expect(backedUp(), contains(other)),
    ),
    (
      'receiving a letter',
      () {
        files.letterToPick = encodeGift(letter(other), 'Alessio');
        return container.read(receiveLetterProvider.notifier).pick();
      },
      () => expect(backedUp()[other]?.sender, 'Alessio'),
    ),
    (
      'deleting a sealed letter',
      () => container
          .read(deleteMessageControllerProvider.notifier)
          .delete(sealed),
      () => expect(backedUp(), isNot(contains(sealed))),
    ),
    (
      'deleting an opened letter',
      () => container
          .read(deleteOpenedMessageControllerProvider.notifier)
          .delete(read),
      () => expect(backedUp(), isNot(contains(read))),
    ),
    (
      'opening a letter that opens when chosen',
      () => container.read(openNowControllerProvider.notifier).open(whenChosen),
      () => expect(backedUp()[whenChosen]?.scheduledFor, isNotNull),
    ),
    (
      'opening a letter for the first time',
      () => container.read(openedMessageProvider(ready).future),
      () => expect(backedUp()[ready]?.openedAt, isNotNull),
    ),
  ];
  for (final (name, change, check) in changes) {
    backupTest('$name is backed up', (tester) async {
      container
        ..listen(letterTransferProvider, (_, _) {})
        ..listen(deleteMessageControllerProvider, (_, _) {})
        ..listen(deleteOpenedMessageControllerProvider, (_, _) {})
        ..listen(openNowControllerProvider, (_, _) {});

      await change();
      await settle(tester);

      expect(host.writes, 1);
      check();
    });
  }

  backupTest('reading an opened letter again writes nothing', (tester) async {
    await container.read(openedMessageProvider(read).future);
    await settle(tester);

    expect(host.writes, 0);
  });

  backupTest('without a folder nothing is written', (tester) async {
    await backup().turnOff();

    await seal('Brand new');
    await settle(tester);

    expect(host.writes, 0);
    expect(status().pending, isFalse);
  });

  backupTest('every failure is told until a backup succeeds', (tester) async {
    final told = <BackupProblem?>[];
    container.listen(
      backupFailureNoticeProvider,
      (_, next) => told.add(next?.problem),
    );
    host.failEveryWrite = 'folder_missing';
    for (var i = 0; i < 2; i++) {
      backup().lettersChanged();
      await settle(tester);
    }
    expect(told, [BackupProblem.folderMissing, BackupProblem.folderMissing]);

    host.failEveryWrite = null;
    backup().lettersChanged();
    await settle(tester);
    expect(told, hasLength(2));
    expect(status().problem, isNull);
    expect(status().lastSuccess, now);

    host.failEveryWrite = 'folder_missing';
    backup().lettersChanged();
    await settle(tester);
    expect(told, hasLength(3));
    // The row still says when a backup last worked.
    expect(status().lastSuccess, now);
  });

  backupTest('writing and deleting a reply back up', (tester) async {
    container.listen(replyControllerProvider(read), (_, _) {});
    final reply = container.read(replyControllerProvider(read).notifier);

    await reply.save('We made it');
    await settle(tester);
    expect(backedUp()[read]!.reply, 'We made it');

    await reply.delete();
    await settle(tester);
    expect(backedUp()[read]!.reply, isNull);
  });

  backupTest('a failed backup is retried after a restart, and told again', (
    tester,
  ) async {
    host.failEveryWrite = 'no_space';
    await seal('Brand new');
    await settle(tester);

    container.dispose();
    container = start();
    await settle(tester);
    expect(host.writes, 2);
    expect(notice()?.problem, BackupProblem.noSpace);

    container.dispose();
    container = start();
    host.failEveryWrite = null;
    await settle(tester);
    expect(notice(), isNull);
    expect(backedUp().values.map((l) => l.body), contains('Brand new'));
    expect(status().pending, isFalse);
  });

  backupTest('a restart with nothing waiting writes nothing', (tester) async {
    await settle(tester);

    expect(host.writes, 0);
  });

  backupTest('flushing writes a waiting backup at once', (tester) async {
    backup().flush();
    await tester.pump();
    expect(host.writes, 0);

    backup().lettersChanged();
    await tester.pump();
    backup().flush();
    await tester.pump();
    expect(host.writes, 1);

    await tester.pump(backupDelay * 2);
    expect(host.writes, 1);
  });

  backupTest('a status that can\'t be read leads to a backup on start', (
    tester,
  ) async {
    container.dispose();
    await const FlutterSecureStorage().write(
      key: 'backup_status',
      value: 'damaged',
    );
    container = start();
    await settle(tester);

    expect(host.writes, 1);
    expect(status().lastSuccess, now);
    expect(status().pending, isFalse);
  });
}
