import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/backup/data/backup_folder_api.g.dart';
import 'package:laternote/features/backup/data/backup_folder_repository.dart';

import '../fake_backup_folder_host.dart';

void main() {
  late FakeBackupFolderHost host;
  late BackupFolderRepository repository;
  const name = BackupFolderRepository.fileName;
  final first = Uint8List.fromList(utf8.encode('first backup'));
  final second = Uint8List.fromList(utf8.encode('second backup, longer'));

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    host = FakeBackupFolderHost()
      ..toPick = PickedFolder(access: 'a', name: 'Laternote');
    repository = BackupFolderRepository(host, const FlutterSecureStorage());
  });

  Future<BackupFolder> pickAndUse() async {
    final folder = (await repository.pick())!;
    await repository.use(folder);
    return folder;
  }

  test('is off until a folder is picked, then remembers it', () async {
    expect(await repository.load(), isNull);

    await pickAndUse();

    final loaded = await repository.load();
    expect(loaded?.access, 'a');
    expect(loaded?.name, 'Laternote');
  });

  test('a cancelled pick keeps the earlier folder', () async {
    await pickAndUse();
    host.toPick = null;

    expect(await repository.pick(), isNull);
    expect((await repository.load())?.access, 'a');
    expect(host.released, isEmpty);
  });

  test('changing the folder releases the earlier one', () async {
    await pickAndUse();
    host.toPick = PickedFolder(access: 'b', name: 'Drive');

    await pickAndUse();

    expect((await repository.load())?.access, 'b');
    expect(host.released, ['a']);
  });

  test('picking the same folder again keeps access to it', () async {
    await pickAndUse();

    await pickAndUse();

    expect(host.released, isEmpty);
  });

  test('turning off forgets and releases the folder', () async {
    await pickAndUse();

    await repository.turnOff();

    expect(await repository.load(), isNull);
    expect(host.released, ['a']);
  });

  test('offers nothing while a folder is chosen or once it was', () async {
    await pickAndUse();
    expect(await repository.letterSealed(), isNull);

    await repository.turnOff();

    for (var letter = 1; letter <= 6; letter++) {
      expect(await repository.letterSealed(), isNull);
    }
  });

  test('backing up twice leaves one file with the latest backup', () async {
    final folder = await pickAndUse();

    await repository.write(folder, first);
    await repository.write(folder, second);

    expect(host.folder('a'), {name: second});
  });

  test('a write that fails halfway keeps the earlier backup', () async {
    final folder = await pickAndUse();
    await repository.write(folder, first);
    host.failWrite = 'no_space';

    await expectLater(
      repository.write(folder, second),
      throwsA(
        isA<BackupError>().having(
          (e) => e.problem,
          'problem',
          BackupProblem.noSpace,
        ),
      ),
    );

    expect(host.folder('a'), {name: first});
  });

  test('a failed rename keeps both the earlier and the new backup', () async {
    final folder = await pickAndUse();
    await repository.write(folder, first);
    host.failReplace = 'unsupported_folder';

    await expectLater(
      repository.write(folder, second),
      throwsA(
        isA<BackupError>().having(
          (e) => e.problem,
          'problem',
          BackupProblem.unsupportedFolder,
        ),
      ),
    );

    expect(host.folder('a'), {
      name: first,
      BackupFolderRepository.partName: second,
    });
  });

  test('a stale handle is replaced by the fresh one', () async {
    final folder = await pickAndUse();
    host.freshAccess = 'a2';

    await repository.write(folder, first);

    expect((await repository.load())?.access, 'a2');
    expect(host.folder('a2'), {name: first});
  });

  test('a picked folder that is given up leaves the earlier one', () async {
    await pickAndUse();
    host.toPick = PickedFolder(access: 'b', name: 'Drive');

    await repository.giveUp((await repository.pick())!);

    expect((await repository.load())?.access, 'a');
    expect(host.released, ['b']);
  });

  test('giving up the folder in use keeps access to it', () async {
    final folder = await pickAndUse();

    await repository.giveUp(folder);

    expect(host.released, isEmpty);
  });

  test('reads the backup in a folder, or null without one', () async {
    final folder = await pickAndUse();
    expect(await repository.read(folder), isNull);

    await repository.write(folder, first);

    expect(await repository.read(folder), first);
  });

  test('a backup too large to read counts as invalid', () async {
    final folder = await pickAndUse();
    host.failRead = 'too_large';

    await expectLater(
      repository.read(folder),
      throwsA(isA<InvalidFileError>()),
    );
  });

  test('remembers how backups went', () async {
    final none = await repository.loadStatus();
    expect((none.lastSuccess, none.problem, none.pending), (null, null, false));

    final at = DateTime.utc(2030, 1, 1, 12);
    await repository.saveStatus(
      BackupStatus(
        lastSuccess: at,
        problem: BackupProblem.noSpace,
        pending: true,
      ),
    );

    final status = await repository.loadStatus();
    expect(status.lastSuccess, at);
    expect(status.problem, BackupProblem.noSpace);
    expect(status.pending, isTrue);
  });

  test('a status that can\'t be read is an error', () async {
    for (final stored in ['', '{}', '{"problem":"unknown","pending":false}']) {
      FlutterSecureStorage.setMockInitialValues({'backup_status': stored});

      await expectLater(
        repository.loadStatus(),
        throwsA(isA<UnexpectedError>()),
      );
    }
  });

  for (final (code, problem) in [
    ('folder_missing', BackupProblem.folderMissing),
    ('permission_lost', BackupProblem.permissionLost),
    ('no_space', BackupProblem.noSpace),
    ('unsupported_folder', BackupProblem.unsupportedFolder),
    ('write_failed', BackupProblem.failed),
    ('something_else', BackupProblem.failed),
  ]) {
    test('native $code is reported as ${problem.name}', () async {
      host.failPick = code;

      await expectLater(
        repository.pick(),
        throwsA(
          isA<BackupError>().having((e) => e.problem, 'problem', problem),
        ),
      );
    });
  }
}
