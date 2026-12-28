import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/app.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/core/ui/hint_arrow.dart';
import 'package:laternote/core/ui/knit.dart';
import 'package:laternote/features/app_lock/data/app_lock_repository.dart';
import 'package:laternote/features/backup/application/automatic_backup.dart';
import 'package:laternote/features/backup/data/backup_folder_repository.dart';
import 'package:laternote/features/home/presentation/home_shell.dart';
import 'package:laternote/features/home/presentation/new_letter_page.dart';
import 'package:laternote/features/messages/data/draft_repository.dart';
import 'package:laternote/features/messages/data/letter_image_repository.dart';
import 'package:laternote/features/messages/data/letter_voice_repository.dart';
import 'package:laternote/features/messages/data/letters_file.dart';
import 'package:laternote/features/messages/presentation/compose_screen.dart';
import 'package:laternote/features/messages/presentation/message_screen.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/data/inbox_grouping_repository.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/data/opened_files_repository.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/home/data/quick_actions_repository.dart';
import 'package:laternote/features/settings/data/appearance_repository.dart';
import 'package:laternote/features/tutorial/data/tutorial_repository.dart';
import 'package:laternote/l10n/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';

import '../features/app_lock/fake_app_lock_repository.dart';
import '../features/backup/fake_backup_encoder.dart';
import '../features/backup/fake_backup_folder_host.dart';
import '../features/messages/fake_draft_repository.dart';
import '../features/messages/fake_inbox_grouping_repository.dart';
import '../features/messages/fake_letter_image_repository.dart';
import '../features/messages/fake_letter_voice_repository.dart';
import '../features/messages/fake_messages_repository.dart';
import '../features/messages/fake_opened_files_repository.dart';
import '../features/notifications/fake_local_notifications_repository.dart';
import '../features/home/fake_quick_actions_repository.dart';
import '../features/settings/fake_appearance_repository.dart';
import '../features/tutorial/fake_tutorial_repository.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  /// Starts the app afresh; passing the same [tutorial] or [appearance] again
  /// is a restart on the same device.
  Future<void> launch(
    WidgetTester tester, {
    FakeTutorialRepository? tutorial,
    FakeAppearanceRepository? appearance,
    FakeLocalNotificationsRepository? notifications,
    FakeOpenedFilesRepository? opened,
    FakeQuickActionsRepository? quickActions,
    FakeBackupFolderHost? backupHost,
    FakeAppLockRepository? appLock,
    FakeMessagesRepository? messages,
    DateTime Function()? clock,
  }) async {
    notifications ??= FakeLocalNotificationsRepository();
    addTearDown(notifications.close);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          tutorialRepositoryProvider.overrideWithValue(
            tutorial ?? FakeTutorialRepository(seen: true, hintDismissed: true),
          ),
          appearanceRepositoryProvider.overrideWithValue(
            appearance ?? FakeAppearanceRepository(),
          ),
          messagesRepositoryProvider.overrideWithValue(
            messages ?? FakeMessagesRepository(),
          ),
          if (clock != null) clockProvider.overrideWithValue(clock),
          appLockRepositoryProvider.overrideWithValue(
            appLock ?? FakeAppLockRepository(),
          ),
          localNotificationsRepositoryProvider.overrideWithValue(
            notifications,
          ),
          inboxGroupingRepositoryProvider.overrideWithValue(
            FakeInboxGroupingRepository(),
          ),
          deviceTimezoneProvider.overrideWithValue(
            const AsyncData('Europe/Rome'),
          ),
          openedFilesRepositoryProvider.overrideWithValue(
            opened ?? FakeOpenedFilesRepository(),
          ),
          quickActionsRepositoryProvider.overrideWithValue(
            quickActions ?? FakeQuickActionsRepository(),
          ),
          backupFolderRepositoryProvider.overrideWithValue(
            BackupFolderRepository(
              backupHost ?? FakeBackupFolderHost(),
              const FlutterSecureStorage(),
            ),
          ),
          backupEncoderProvider.overrideWithValue(const FakeBackupEncoder()),
          draftRepositoryProvider.overrideWithValue(FakeDraftRepository()),
          letterImageRepositoryProvider.overrideWithValue(
            FakeLetterImageRepository(),
          ),
          letterVoiceRepositoryProvider.overrideWithValue(
            FakeLetterVoiceRepository(),
          ),
        ],
        child: const LaternoteApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Tall enough that Settings builds every row.
  void tallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('the first launch shows the tutorial before home', (
    tester,
  ) async {
    await launch(tester, tutorial: FakeTutorialRepository());

    expect(find.text('Step 1 of 4'), findsOneWidget);
    expect(find.text('Inbox'), findsNothing);
  });

  testWidgets('skipping goes home, also after a restart', (tester) async {
    final tutorial = FakeTutorialRepository();
    await launch(tester, tutorial: tutorial);

    await tap(tester, find.text('Skip'));
    expect(find.text('Inbox'), findsOneWidget);

    await launch(tester, tutorial: tutorial);
    expect(find.text('Inbox'), findsOneWidget);
    expect(find.text('Step 1 of 4'), findsNothing);
  });

  testWidgets('finishing goes home, also after a restart', (tester) async {
    final tutorial = FakeTutorialRepository();
    await launch(tester, tutorial: tutorial);

    for (var i = 0; i < 3; i++) {
      await tap(tester, find.text('Next'));
    }
    await tap(tester, find.text('Finish'));
    expect(find.text('Inbox'), findsOneWidget);

    await launch(tester, tutorial: tutorial);
    expect(find.text('Inbox'), findsOneWidget);
  });

  testWidgets('closed midway, the tutorial shows again', (tester) async {
    final tutorial = FakeTutorialRepository();
    await launch(tester, tutorial: tutorial);
    await tap(tester, find.text('Next'));

    await launch(tester, tutorial: tutorial);

    expect(find.text('Step 1 of 4'), findsOneWidget);
  });

  testWidgets('the tutorial never asks for notifications', (tester) async {
    final notifications = FakeLocalNotificationsRepository(
      status: NotificationAccess.notDetermined,
    );
    await launch(
      tester,
      tutorial: FakeTutorialRepository(),
      notifications: notifications,
    );

    for (var i = 0; i < 3; i++) {
      await tap(tester, find.text('Next'));
    }
    await tap(tester, find.text('Finish'));

    expect(notifications.calls, isNot(contains('requestPermission')));
  });

  testWidgets('the New message arrow goes away for good once compose opens', (
    tester,
  ) async {
    final tutorial = FakeTutorialRepository();
    await launch(tester, tutorial: tutorial);
    await tap(tester, find.text('Skip'));
    expect(find.byType(HintArrow), findsOneWidget);

    await tap(tester, find.byType(NewLetterPage));
    await tap(tester, find.byType(BackButton));
    expect(find.text('Inbox'), findsOneWidget);
    expect(find.byType(HintArrow), findsNothing);

    await launch(tester, tutorial: tutorial);
    expect(find.byType(HintArrow), findsNothing);
  });

  testWidgets('a New message arrow that cannot be saved still goes away', (
    tester,
  ) async {
    await launch(tester, tutorial: FakeTutorialRepository(failSave: true));
    await tap(tester, find.text('Skip'));

    await tap(tester, find.byType(NewLetterPage));
    await tap(tester, find.byType(BackButton));

    expect(find.byType(HintArrow), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unreadable seen flag opens home', (tester) async {
    await launch(tester, tutorial: FakeTutorialRepository(failRead: true));

    expect(find.text('Inbox'), findsOneWidget);
  });

  testWidgets('a seen flag that cannot be saved still opens home', (
    tester,
  ) async {
    await launch(tester, tutorial: FakeTutorialRepository(failSave: true));

    await tap(tester, find.text('Skip'));

    expect(find.text('Inbox'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  Future<void> replay(WidgetTester tester) async {
    await tap(tester, find.byTooltip('Settings'));
    await tap(tester, find.text('How Laternote works'));
    expect(find.text('Step 1 of 4'), findsOneWidget);
  }

  for (final (name, close) in <(String, Future<void> Function(WidgetTester))>[
    ('Skip', (tester) => tester.tap(find.text('Skip'))),
    ('the back arrow', (tester) => tester.tap(find.byType(BackButton))),
    ('system back', (tester) => tester.binding.handlePopRoute()),
    (
      'Finish',
      (tester) async {
        for (var i = 0; i < 3; i++) {
          await tap(tester, find.text('Next'));
        }
        await tester.tap(find.text('Finish'));
      },
    ),
  ]) {
    testWidgets('a replay closed with $name returns to Settings', (
      tester,
    ) async {
      tallScreen(tester);
      await launch(tester);
      await replay(tester);
      await tap(tester, find.text('Next'));
      await tap(tester, find.text('Back'));

      await close(tester);
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Export letters'), findsOneWidget);

      // The next replay starts over.
      await tap(tester, find.text('How Laternote works'));
      expect(find.text('Step 1 of 4'), findsOneWidget);
    });
  }

  group('quick actions', () {
    testWidgets('Seal a letter on first launch shows the tutorial, then '
        'compose, and back goes home', (tester) async {
      final quickActions = FakeQuickActionsRepository()
        ..launchAction = QuickAction.sealLetter;
      await launch(
        tester,
        tutorial: FakeTutorialRepository(),
        quickActions: quickActions,
      );

      expect(find.text('Step 1 of 4'), findsOneWidget);

      await tap(tester, find.text('Skip'));

      expect(find.byType(ComposeScreen), findsOneWidget);

      await tap(tester, find.byType(BackButton));

      expect(find.text('Inbox'), findsOneWidget);
    });

    testWidgets('Sealed letters while running opens the Sealed tab', (
      tester,
    ) async {
      final quickActions = FakeQuickActionsRepository();
      await launch(tester, quickActions: quickActions);

      quickActions.use(QuickAction.sealedLetters);
      await tester.pumpAndSettle();

      expect(find.textContaining('Nothing sealed yet'), findsOneWidget);
    });
  });

  testWidgets('a fresh launch after the tutorial opens home', (tester) async {
    await launch(tester);

    expect(find.text('Inbox'), findsOneWidget);
    expect(find.textContaining('Nothing has opened yet'), findsOneWidget);
    expect(find.byType(NewLetterPage), findsOneWidget);
  });

  testWidgets('follows the OS light/dark setting', (tester) async {
    await launch(tester);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme, appTheme);
    expect(app.darkTheme, appDarkTheme);
    expect(app.themeMode, ThemeMode.system);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.text('Inbox'))).brightness,
      Brightness.dark,
    );
  });

  for (final (label, mode, system, shown) in [
    ('System', ThemeMode.system, Brightness.dark, Brightness.dark),
    ('Light', ThemeMode.light, Brightness.dark, Brightness.light),
    ('Dark', ThemeMode.dark, Brightness.light, Brightness.dark),
  ]) {
    testWidgets('choosing $label applies at once and survives a restart', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = system;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final appearance = FakeAppearanceRepository(
        // Start from another choice, so each one is a change.
        stored: mode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light,
      );
      void expectShown(Finder finder) {
        final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(app.themeMode, mode);
        final theme = Theme.of(tester.element(finder));
        expect(theme.brightness, shown);
        expect(
          theme.extension<Knit>(),
          shown == Brightness.dark ? Knit.dark : Knit.light,
        );
      }

      await launch(tester, appearance: appearance);
      await tap(tester, find.byTooltip('Settings'));
      await tap(tester, find.widgetWithText(ListTile, 'Appearance'));
      await tap(
        tester,
        find.widgetWithText(RadioListTile<ThemeMode>, label),
      );
      expectShown(find.widgetWithText(ListTile, 'Appearance'));

      await launch(tester, appearance: appearance);
      expectShown(find.text('Inbox'));
    });
  }

  testWidgets('an unreadable appearance follows the system', (tester) async {
    await launch(
      tester,
      appearance: FakeAppearanceRepository(
        stored: ThemeMode.dark,
        failRead: true,
      ),
    );

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.system);
  });

  testWidgets(
    'settings has notifications, appearance, writing prompts, export, '
    'import, opening a letter, tutorial, privacy and version',
    (
      tester,
    ) async {
      tallScreen(tester);
      await launch(tester);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Appearance'), findsNWidgets(2)); // header and row
      expect(find.text('Writing prompts'), findsOneWidget);
      expect(find.text('Export letters'), findsOneWidget);
      expect(find.text('Import letters'), findsOneWidget);
      expect(find.text('Open a letter file'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Version'), 100);
      expect(find.text('Version'), findsOneWidget);
      expect(find.text('Open-source licenses'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(ListTile).last,
          matching: find.text('Version'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Privacy & data'));
      await tester.pumpAndSettle();

      expect(find.text('Sealed messages stay on this device'), findsOneWidget);
    },
  );

  group('letter files opened with the app', () {
    Uint8List gift({required DateTime opens}) => encodeGift(
      LetterRow(
        id: '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e',
        body: 'For you',
        scheduledFor: opens,
        timezone: 'Europe/Rome',
        createdAt: DateTime.utc(2025),
      ),
      'Alessio',
    );

    testWidgets('the file that launched the app is added and shown in '
        'Sealed', (tester) async {
      final opened = FakeOpenedFilesRepository(
        pending: gift(opens: DateTime.utc(2099, 3, 12, 9)),
      );
      await launch(tester, opened: opened);

      expect(
        find.textContaining('A letter from Alessio arrived.'),
        findsOneWidget,
      );
      expect(
        tester.widget<HomeShell>(find.byType(HomeShell)).initialTab,
        HomeTab.sealed,
      );
    });

    testWidgets('a file opened while the app runs is added too', (
      tester,
    ) async {
      final opened = FakeOpenedFilesRepository();
      await launch(tester, opened: opened);

      opened.open(gift(opens: DateTime.utc(2020)));
      await tester.pumpAndSettle();

      expect(
        find.text('A letter from Alessio arrived, ready to open.'),
        findsOneWidget,
      );
      expect(
        tester.widget<HomeShell>(find.byType(HomeShell)).initialTab,
        HomeTab.inbox,
      );
    });

    testWidgets('an invalid file says so and adds nothing', (tester) async {
      final opened = FakeOpenedFilesRepository(
        pending: Uint8List.fromList([1, 2, 3]),
      );
      await launch(tester, opened: opened);

      expect(
        find.text(AppLocalizationsEn().errorInvalidLetterFile),
        findsOneWidget,
      );
    });
  });

  testWidgets('a failed automatic backup is told on any screen, and leaving '
      'the app backs up at once', (tester) async {
    FlutterSecureStorage.setMockInitialValues({
      'backup_folder_access': 'a',
      'backup_folder_name': 'Laternote',
    });
    final host = FakeBackupFolderHost()..failEveryWrite = 'no_space';
    await launch(tester, backupHost: host);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeShell)),
    );

    container.read(automaticBackupProvider.notifier).lettersChanged();
    await tester.pump();
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    await tester.pump();

    expect(host.writes, 1);
    expect(
      find.text(
        "Automatic backup failed. There isn't enough space for the backup. "
        'The previous backup is unchanged.',
      ),
      findsOneWidget,
    );
  });

  group('app lock', () {
    const id = '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e';

    late FakeAppLockRepository appLock;
    late DateTime now;

    setUp(() {
      appLock = FakeAppLockRepository(enabled: true);
      now = DateTime(2026, 12, 13, 12);
      // In use, as after a real launch.
      TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      );
    });

    /// Leaves the app for [away] and comes back.
    Future<void> leave(WidgetTester tester, Duration away) async {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.idle();
      now = now.add(away);
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      // The first frame on the way back.
      await tester.pump();
    }

    Future<void> resume(WidgetTester tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    }

    testWidgets('home is not built until unlocked', (tester) async {
      appLock.result = UnlockResult.cancelled;
      await launch(tester, appLock: appLock);

      expect(find.text('Laternote is locked'), findsOneWidget);
      expect(find.byType(HomeShell, skipOffstage: false), findsNothing);
      // Asked once by itself.
      expect(appLock.prompts, ['Unlock to see your letters']);

      appLock.result = UnlockResult.unlocked;
      await tap(tester, find.text('Unlock'));

      expect(find.text('Laternote is locked'), findsNothing);
      expect(find.text('Inbox'), findsOneWidget);
    });

    testWidgets('a letter opened from a notification comes after the unlock', (
      tester,
    ) async {
      appLock.result = UnlockResult.cancelled;
      await launch(
        tester,
        appLock: appLock,
        messages: FakeMessagesRepository()..available.add(released(id)),
        notifications: FakeLocalNotificationsRepository()..launchId = id,
      );
      expect(find.byType(MessageScreen, skipOffstage: false), findsNothing);

      appLock.result = UnlockResult.unlocked;
      await tap(tester, find.text('Unlock'));

      expect(find.byType(MessageScreen), findsOneWidget);
    });

    testWidgets('a letter tapped after a long time away waits too', (
      tester,
    ) async {
      final notifications = FakeLocalNotificationsRepository();
      await launch(
        tester,
        appLock: appLock,
        clock: () => now,
        messages: FakeMessagesRepository()..available.add(released(id)),
        notifications: notifications,
      );
      appLock.result = UnlockResult.cancelled;
      await leave(tester, const Duration(minutes: 5));
      notifications.taps.add(id);
      await resume(tester);
      expect(find.byType(MessageScreen, skipOffstage: false), findsNothing);

      appLock.result = UnlockResult.unlocked;
      await tap(tester, find.text('Unlock'));

      expect(find.byType(MessageScreen), findsOneWidget);
    });

    testWidgets('coming back after a minute locks before anything is drawn, '
        'and unlocking goes on where it was', (tester) async {
      await launch(tester, appLock: appLock, clock: () => now);
      await tap(tester, find.byType(NewLetterPage));
      await tester.enterText(find.byType(TextField).first, 'A secret');

      appLock.result = UnlockResult.cancelled;
      await leave(tester, const Duration(minutes: 1));
      expect(find.text('Laternote is locked'), findsOneWidget);
      expect(find.text('A secret'), findsNothing);
      // The system refuses its prompt until the app is in use again.
      expect(appLock.prompts, hasLength(1));

      await resume(tester);
      expect(appLock.prompts, hasLength(2));
      expect(appLock.uncovered, 1);
      expect(find.text('A secret'), findsNothing);

      appLock.result = UnlockResult.unlocked;
      await tap(tester, find.text('Unlock'));
      expect(find.text('A secret'), findsOneWidget);
    });

    testWidgets('coming back sooner does not lock', (tester) async {
      await launch(tester, appLock: appLock, clock: () => now);

      await leave(tester, const Duration(seconds: 59));
      expect(find.text('Inbox'), findsOneWidget);
      await resume(tester);

      expect(find.text('Inbox'), findsOneWidget);
      expect(appLock.prompts, hasLength(1));
    });

    testWidgets('back does not move the hidden screens', (tester) async {
      final handlesBack = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
            handlesBack.add(call.arguments);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await launch(tester, appLock: appLock, clock: () => now);
      await tap(tester, find.byType(NewLetterPage));
      expect(handlesBack.last, isTrue);

      appLock.result = UnlockResult.cancelled;
      await leave(tester, const Duration(minutes: 5));
      await resume(tester);
      expect(handlesBack.last, isFalse);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      appLock.result = UnlockResult.unlocked;
      await tap(tester, find.text('Unlock'));
      expect(find.byType(ComposeScreen), findsOneWidget);
      expect(handlesBack.last, isTrue);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('a letter file opened while locked is told after the unlock', (
      tester,
    ) async {
      appLock.result = UnlockResult.cancelled;
      final messages = FakeMessagesRepository();
      await launch(
        tester,
        appLock: appLock,
        messages: messages,
        opened: FakeOpenedFilesRepository(
          pending: encodeGift(
            LetterRow(
              id: id,
              body: 'For you',
              scheduledFor: DateTime.utc(2099),
              timezone: 'Europe/Rome',
              createdAt: DateTime.utc(2025),
            ),
            'Alessio',
          ),
        ),
      );
      expect(find.textContaining('Alessio'), findsNothing);

      appLock.result = UnlockResult.unlocked;
      await tap(tester, find.text('Unlock'));

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('Alessio'), findsWidgets);
    });

    testWidgets('a failed unlock says so and stays locked', (tester) async {
      appLock.error = const UnlockError();
      await launch(tester, appLock: appLock);

      expect(find.text("Couldn't unlock. Please try again."), findsOneWidget);
      expect(find.text('Inbox'), findsNothing);
    });

    testWidgets('a removed device lock turns it off and says so', (
      tester,
    ) async {
      appLock.deviceLock = false;
      await launch(tester, appLock: appLock);

      expect(find.text('App lock is off'), findsOneWidget);
      expect(find.text('Inbox'), findsNothing);

      await tap(tester, find.text('Continue'));
      expect(find.text('Inbox'), findsOneWidget);

      await launch(tester, appLock: appLock);
      expect(find.text('Inbox'), findsOneWidget);
    });

    testWidgets('screen readers get the lock screen and nothing under it', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await launch(tester, appLock: appLock, clock: () => now);
      appLock.result = UnlockResult.cancelled;
      await leave(tester, const Duration(minutes: 5));
      await resume(tester);

      expect(
        tester.getSemantics(find.text('Laternote is locked')),
        isSemantics(
          label: 'Laternote is locked',
          isHeader: true,
          namesRoute: true,
        ),
      );
      expect(
        tester.getSemantics(find.widgetWithText(FilledButton, 'Unlock')),
        isSemantics(label: 'Unlock', isButton: true, isEnabled: true),
      );
      expect(find.bySemanticsLabel(RegExp('Inbox')), findsNothing);
      handle.dispose();
    });
  });
}
