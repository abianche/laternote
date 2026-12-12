import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/features/backup/application/automatic_backup.dart';
import 'package:laternote/features/backup/application/backup.dart';
import 'package:laternote/features/backup/data/backup_folder_api.g.dart';
import 'package:laternote/features/backup/data/backup_folder_repository.dart';
import 'package:laternote/features/messages/data/letters_file.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';

import '../fake_backup_folder_host.dart';

final now = DateTime.utc(2030, 1, 1, 12);

void main() {
  late AppDatabase db;
  late FakeBackupFolderHost host;
  late ProviderContainer container;

  Backup backup() => container.read(backupProvider.notifier);
  AsyncValue<BackupOutcome?> state() => container.read(backupProvider);
  Future<List<LetterRow>> letters(AppDatabase db) =>
      (db.select(db.letters)..orderBy([(l) => OrderingTerm.asc(l.id)])).get();

  Future<void> add(String id) => db
      .into(db.letters)
      .insert(
        LetterRow(
          id: id,
          body: 'Body of $id',
          scheduledFor: now.add(const Duration(days: 1)),
          timezone: 'Europe/Rome',
          createdAt: DateTime.utc(2029, 6, 1),
        ),
      );

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    host = FakeBackupFolderHost()
      ..toPick = PickedFolder(access: 'a', name: 'Laternote');
    container = ProviderContainer.test(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        backupFolderRepositoryProvider.overrideWithValue(
          BackupFolderRepository(host, const FlutterSecureStorage()),
        ),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    container.listen(backupProvider, (_, _) {});
    await add('0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e');
  });

  test('choosing a folder shows it', () async {
    expect(await container.read(backupFolderProvider.future), isNull);

    await backup().chooseFolder();

    final folder = await container.read(backupFolderProvider.future);
    expect(folder?.name, 'Laternote');
    expect(state().value, isNull);
  });

  test(
    'backing up twice leaves one file that imports as the letters',
    () async {
      await backup().chooseFolder();
      await backup().backUpNow();
      await add('5c9d8e7f-1a2b-4c3d-8e4f-5a6b7c8d9e0f');

      await backup().backUpNow();

      final files = host.folder('a');
      expect(files.keys, [BackupFolderRepository.fileName]);
      // Import reads the file as is, on another device.
      final other = AppDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      final added = await MessagesRepository(
        other,
        () => now,
        () => 'unused',
      ).importLetters(decodeLetters(files[BackupFolderRepository.fileName]!));
      expect(added, 2);
      expect(await letters(other), await letters(db));
      expect(state().value, isA<BackedUp>());
    },
  );

  test('a failed backup reports why', () async {
    await backup().chooseFolder();
    host.failEveryWrite = 'permission_lost';

    await backup().backUpNow();

    expect(
      state().error,
      isA<BackupError>().having(
        (e) => e.problem,
        'problem',
        BackupProblem.permissionLost,
      ),
    );
  });

  test('turning off hides the folder', () async {
    await backup().chooseFolder();

    await backup().turnOff();

    expect(await container.read(backupFolderProvider.future), isNull);
  });

  test('choosing a folder backs up to it straight away', () async {
    await backup().chooseFolder();
    // Waits for the first backup, which runs on its own.
    await container.read(automaticBackupProvider.notifier).backUpNow();

    expect(
      decodeLetters(
        host.folder('a')[BackupFolderRepository.fileName]!,
      ).map((l) => l.body),
      ['Body of 0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e'],
    );
  });

  test(
    'a folder whose backup has nothing new is used without asking',
    () async {
      host.folder('a')[BackupFolderRepository.fileName] = encodeLetters(
        await letters(db),
        now,
      );

      await backup().chooseFolder();

      expect(state().value, isNull);
      expect((await container.read(backupFolderProvider.future))?.access, 'a');
    },
  );

  test('a folder whose backup can\'t be checked is not used', () async {
    host.failRead = 'write_failed';

    await backup().chooseFolder();

    expect(state().error, isA<BackupError>());
    expect(await container.read(backupFolderProvider.future), isNull);
    expect(host.released, ['a']);
    expect(host.writes, 0);
  });
}
