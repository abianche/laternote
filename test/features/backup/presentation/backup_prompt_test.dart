import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/localization.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/features/backup/application/automatic_backup.dart';
import 'package:laternote/features/backup/data/backup_folder_api.g.dart';
import 'package:laternote/features/backup/data/backup_folder_repository.dart';
import 'package:laternote/features/backup/presentation/backup_prompt.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_backup_encoder.dart';
import '../fake_backup_folder_host.dart';

void main() {
  late FakeBackupFolderHost host;
  late BackupFolderRepository repository;
  final prompt = find.text('Keep a copy of your letters?');
  var done = 0;

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => DateTime(2030, 1, 1, 12)),
          backupEncoderProvider.overrideWithValue(const FakeBackupEncoder()),
          backupFolderRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          locale: locale,
          supportedLocales: appSupportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () async {
                  await offerBackup(context, ref);
                  done++;
                },
                child: const Text('Seal'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  setUp(() {
    done = 0;
    FlutterSecureStorage.setMockInitialValues({});
    host = FakeBackupFolderHost()
      ..toPick = PickedFolder(access: 'a', name: 'Drive');
    repository = BackupFolderRepository(host, const FlutterSecureStorage());
  });

  testWidgets('asks after the first letter, then a last time after the fifth', (
    tester,
  ) async {
    await pump(tester);

    await tap(tester, 'Seal');
    expect(prompt, findsOneWidget);
    expect(find.text('Not now'), findsNothing);
    await tap(tester, 'Ask me later');

    for (var letter = 2; letter <= 4; letter++) {
      await tap(tester, 'Seal');
      expect(prompt, findsNothing, reason: 'letter $letter');
    }

    await tap(tester, 'Seal');
    expect(prompt, findsOneWidget);
    expect(find.text('Ask me later'), findsNothing);
    await tap(tester, 'Not now');

    await tap(tester, 'Seal');
    expect(prompt, findsNothing);
    expect(done, 6);
    expect(await repository.load(), isNull);
  });

  testWidgets(
    'says that losing the device loses the letters on Android only',
    (tester) async {
      await pump(tester);

      await tap(tester, 'Seal');

      expect(
        find.textContaining('if you lose it, you lose them'),
        defaultTargetPlatform == TargetPlatform.android
            ? findsOneWidget
            : findsNothing,
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  for (final locale in appSupportedLocales) {
    testWidgets(
      'can be read and answered on a small screen with large text ($locale)',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await pump(tester, locale: locale);
        final l10n = lookupAppLocalizations(locale);
        final body = find.text(
          defaultTargetPlatform == TargetPlatform.android
              ? l10n.backupPromptBodyAndroid
              : l10n.backupPromptBody,
        );

        await tap(tester, 'Seal');

        expect(tester.takeException(), isNull);
        final later = find.text(l10n.backupPromptLater);
        final choose = find.text(l10n.backupChooseFolder);
        expect(later.hitTestable(), findsOneWidget);
        expect(choose.hitTestable(), findsOneWidget);

        final scroll = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(SingleChildScrollView),
        );
        final visible = tester.getRect(scroll);
        expect(
          tester.getTopLeft(find.text(l10n.backupPromptTitle)).dy,
          greaterThanOrEqualTo(visible.top),
        );
        await tester.drag(scroll, const Offset(0, -5000));
        await tester.pumpAndSettle();
        expect(
          tester.getBottomLeft(body).dy,
          lessThanOrEqualTo(visible.bottom),
        );
        // A useful part of the text shows at once, not a sliver.
        expect(visible.height, greaterThan(150));

        await tester.tap(later);
        await tester.pumpAndSettle();
        expect(done, 1);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );
  }

  testWidgets('choosing a folder backs up to it, with no other warning', (
    tester,
  ) async {
    await pump(tester);

    await tap(tester, 'Seal');
    await tap(tester, 'Choose folder');

    expect(find.byType(AlertDialog), findsNothing);
    expect((await repository.load())?.name, 'Drive');
    expect(host.folder('a').keys, [BackupFolderRepository.fileName]);
    expect(done, 1);
  });

  testWidgets('cancelling the picker asks again after the fifth letter', (
    tester,
  ) async {
    host.toPick = null;
    await pump(tester);

    await tap(tester, 'Seal');
    await tap(tester, 'Choose folder');
    expect(done, 1);
    for (var letter = 2; letter <= 5; letter++) {
      await tap(tester, 'Seal');
    }

    expect(prompt, findsOneWidget);
  });

  testWidgets('asks about a backup already in the folder', (tester) async {
    host.folder('a')[BackupFolderRepository.fileName] = utf8.encode('{');
    await pump(tester);

    await tap(tester, 'Seal');
    await tap(tester, 'Choose folder');
    expect(find.text('This folder already has a backup'), findsOneWidget);
    expect(done, 0);
    await tap(tester, 'Replace backup');

    expect((await repository.load())?.name, 'Drive');
    expect(done, 1);
  });

  testWidgets('says why a folder can\'t be used', (tester) async {
    host.failPick = 'unsupported_folder';
    await pump(tester);

    await tap(tester, 'Seal');
    await tap(tester, 'Choose folder');

    expect(
      find.text("This folder can't hold backups. Choose another one."),
      findsOneWidget,
    );
    expect(done, 1);
  });

  testWidgets('storage that can\'t be read asks nothing', (tester) async {
    FlutterSecureStorage.setMockInitialValues({'backup_offer_seals': 'x'});
    await pump(tester);

    await tap(tester, 'Seal');

    expect(prompt, findsNothing);
    expect(done, 1);
  });
}
