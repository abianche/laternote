import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/localization.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/features/backup/application/automatic_backup.dart';
import 'package:laternote/features/backup/data/backup_folder_api.g.dart';
import 'package:laternote/features/backup/data/backup_folder_repository.dart';
import 'package:laternote/features/backup/presentation/backup_tiles.dart';
import 'package:laternote/features/messages/data/letters_file.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_backup_encoder.dart';
import '../fake_backup_folder_host.dart';

void main() {
  late FakeBackupFolderHost host;
  late AppDatabase db;

  Future<void> pump(WidgetTester tester) async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => DateTime(2030, 1, 1, 12)),
          backupEncoderProvider.overrideWithValue(const FakeBackupEncoder()),
          backupFolderRepositoryProvider.overrideWithValue(
            BackupFolderRepository(host, const FlutterSecureStorage()),
          ),
        ],
        child: MaterialApp(
          theme: appTheme,
          locale: const Locale('en'),
          supportedLocales: appSupportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const Scaffold(body: BackupTiles()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final warning = find.text('Back up to a folder?');

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    host = FakeBackupFolderHost()
      ..toPick = PickedFolder(access: 'a', name: 'Laternote');
  });

  testWidgets('warns before the first folder pick', (tester) async {
    await pump(tester);
    expect(find.text('Back up now'), findsNothing);

    await tester.tap(find.text('Backup folder'));
    await tester.pumpAndSettle();
    expect(warning, findsOneWidget);

    await tester.tap(find.text('Choose folder'));
    await tester.pumpAndSettle();

    expect(find.text('Backing up to Laternote'), findsOneWidget);
    expect(find.text('Back up now'), findsOneWidget);
  });

  testWidgets('cancelling the warning picks nothing', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Backup folder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Off.'), findsOneWidget);
  });

  testWidgets('changing the folder doesn\'t warn again', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Backup folder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose folder'));
    await tester.pumpAndSettle();
    host.toPick = PickedFolder(access: 'b', name: 'Drive');

    await tester.tap(find.text('Backup folder'));
    await tester.pumpAndSettle();
    expect(warning, findsNothing);
    await tester.tap(find.text('Change folder'));
    await tester.pumpAndSettle();

    expect(find.text('Backing up to Drive'), findsOneWidget);
  });

  testWidgets('turning off hides Back up now', (tester) async {
    FlutterSecureStorage.setMockInitialValues({
      'backup_folder_access': 'a',
      'backup_folder_name': 'Laternote',
    });
    await pump(tester);

    await tester.tap(find.text('Backup folder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turn off'));
    await tester.pumpAndSettle();

    expect(find.text('Back up now'), findsNothing);
    expect(host.released, ['a']);
  });

  testWidgets('reports a backup and why one failed', (tester) async {
    FlutterSecureStorage.setMockInitialValues({
      'backup_folder_access': 'a',
      'backup_folder_name': 'Laternote',
    });
    await pump(tester);

    await tester.tap(find.text('Back up now'));
    await tester.pumpAndSettle();
    expect(find.text('Letters backed up'), findsOneWidget);
    expect(host.folder('a').keys, [BackupFolderRepository.fileName]);

    host.failWrite = 'folder_missing';
    await tester.tap(find.text('Back up now'));
    await tester.pumpAndSettle();
    expect(
      find.text("The backup folder can't be found. Choose it again."),
      findsOneWidget,
    );
  });

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  void chosen({String? status}) => FlutterSecureStorage.setMockInitialValues({
    'backup_folder_access': 'a',
    'backup_folder_name': 'Laternote',
    'backup_status': ?status,
  });

  testWidgets('shows when the last backup succeeded', (tester) async {
    await pump(tester);

    await tap(tester, 'Backup folder');
    await tap(tester, 'Choose folder');

    expect(find.textContaining('Last backup: Tue, Jan 1'), findsOneWidget);
  });

  testWidgets('says why backups fail and offers to choose the folder again', (
    tester,
  ) async {
    chosen(
      status:
          '{"lastSuccess":"2029-12-31T12:00:00.000Z",'
          '"problem":"folderMissing","pending":false}',
    );
    await pump(tester);

    expect(
      find.text(
        "Backup to Laternote isn't working. The backup folder can't be "
        'found. Choose it again.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Last backup: Mon, Dec 31'), findsOneWidget);
    host.toPick = PickedFolder(access: 'b', name: 'Drive');

    await tap(tester, 'Backup folder');
    await tap(tester, 'Choose folder again');

    expect(find.text('Backing up to Drive'), findsOneWidget);
    expect(find.textContaining("isn't working"), findsNothing);
  });

  group('a picked folder that already has a backup', () {
    final letter = LetterRow(
      id: '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e',
      body: 'From before',
      scheduledFor: DateTime.utc(2031),
      timezone: 'Europe/Rome',
      createdAt: DateTime.utc(2029),
    );
    final question = find.text('This folder already has a backup');
    late Uint8List existing;

    setUp(() {
      chosen();
      host.toPick = PickedFolder(access: 'b', name: 'Drive');
      existing = encodeLetters([letter], DateTime.utc(2029));
      host.folder('b')[BackupFolderRepository.fileName] = existing;
    });

    Future<void> change(WidgetTester tester) async {
      await pump(tester);
      await tap(tester, 'Backup folder');
      await tap(tester, 'Change folder');
    }

    testWidgets('can add its letters', (tester) async {
      await change(tester);
      expect(question, findsOneWidget);
      expect(find.textContaining('has 1 letter'), findsOneWidget);

      await tap(tester, 'Add letters');

      expect(find.text('1 letter added'), findsOneWidget);
      expect(find.text('Backing up to Drive'), findsOneWidget);
      expect((await db.select(db.letters).get()).single.body, 'From before');
    });

    testWidgets('can be replaced', (tester) async {
      await change(tester);

      await tap(tester, 'Replace backup');

      expect(find.text('Backing up to Drive'), findsOneWidget);
      expect(
        decodeLetters(host.folder('b')[BackupFolderRepository.fileName]!),
        isEmpty,
      );
    });

    testWidgets('can be left alone', (tester) async {
      await change(tester);

      await tap(tester, 'Cancel');

      expect(find.text('Backing up to Laternote'), findsOneWidget);
      expect(host.folder('b')[BackupFolderRepository.fileName], existing);
      expect(host.released, ['b']);
    });

    testWidgets('that can\'t be read is only replaced on request', (
      tester,
    ) async {
      host.folder('b')[BackupFolderRepository.fileName] = Uint8List(3);
      await change(tester);

      expect(find.textContaining("can't read the backup"), findsOneWidget);
      expect(find.text('Add letters'), findsNothing);
      expect(host.writes, 0);
    });
  });
}
