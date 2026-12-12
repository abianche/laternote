import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/localization.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/features/backup/data/backup_folder_api.g.dart';
import 'package:laternote/features/backup/data/backup_folder_repository.dart';
import 'package:laternote/features/backup/presentation/backup_tiles.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_backup_folder_host.dart';

void main() {
  late FakeBackupFolderHost host;

  Future<void> pump(WidgetTester tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          backupFolderRepositoryProvider.overrideWithValue(
            BackupFolderRepository(host, const FlutterSecureStorage()),
          ),
        ],
        child: MaterialApp(
          theme: appTheme,
          locale: const Locale('en'),
          supportedLocales: appSupportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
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
}
