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

  test('is off until a folder is picked, then remembers it', () async {
    expect(await repository.load(), isNull);

    await repository.pick();

    final loaded = await repository.load();
    expect(loaded?.access, 'a');
    expect(loaded?.name, 'Laternote');
  });

  test('a cancelled pick keeps the earlier folder', () async {
    await repository.pick();
    host.toPick = null;

    expect(await repository.pick(), isNull);
    expect((await repository.load())?.access, 'a');
    expect(host.released, isEmpty);
  });

  test('changing the folder releases the earlier one', () async {
    await repository.pick();
    host.toPick = PickedFolder(access: 'b', name: 'Drive');

    await repository.pick();

    expect((await repository.load())?.access, 'b');
    expect(host.released, ['a']);
  });

  test('picking the same folder again keeps access to it', () async {
    await repository.pick();

    await repository.pick();

    expect(host.released, isEmpty);
  });

  test('turning off forgets and releases the folder', () async {
    await repository.pick();

    await repository.turnOff();

    expect(await repository.load(), isNull);
    expect(host.released, ['a']);
  });

  test('backing up twice leaves one file with the latest backup', () async {
    final folder = (await repository.pick())!;

    await repository.write(folder, first);
    await repository.write(folder, second);

    expect(host.folder('a'), {name: second});
  });

  test('a write that fails halfway keeps the earlier backup', () async {
    final folder = (await repository.pick())!;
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
    final folder = (await repository.pick())!;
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
    final folder = (await repository.pick())!;
    host.freshAccess = 'a2';

    await repository.write(folder, first);

    expect((await repository.load())?.access, 'a2');
    expect(host.folder('a2'), {name: first});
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
