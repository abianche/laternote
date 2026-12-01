import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/app.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/features/messages/application/compose_controllers.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/tutorial/data/tutorial_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../features/messages/fake_messages_repository.dart';
import '../features/notifications/fake_local_notifications_repository.dart';
import '../features/tutorial/fake_tutorial_repository.dart';

void main() {
  /// Starts the app afresh; passing the same [tutorial] again is a restart on
  /// the same device.
  Future<void> launch(
    WidgetTester tester, {
    FakeTutorialRepository? tutorial,
    FakeLocalNotificationsRepository? notifications,
  }) async {
    notifications ??= FakeLocalNotificationsRepository();
    addTearDown(notifications.close);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          tutorialRepositoryProvider.overrideWithValue(
            tutorial ?? FakeTutorialRepository(seen: true),
          ),
          messagesRepositoryProvider.overrideWithValue(
            FakeMessagesRepository(),
          ),
          localNotificationsRepositoryProvider.overrideWithValue(
            notifications,
          ),
          deviceTimezoneProvider.overrideWithValue(
            const AsyncData('Europe/Rome'),
          ),
        ],
        child: const LaternoteApp(),
      ),
    );
    await tester.pumpAndSettle();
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

  testWidgets('a fresh launch after the tutorial opens home', (tester) async {
    await launch(tester);

    expect(find.text('Inbox'), findsOneWidget);
    expect(find.textContaining('Nothing has opened yet'), findsOneWidget);
    expect(find.text('New message'), findsOneWidget);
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

  testWidgets(
    'settings has notifications, export, import, tutorial, privacy and version',
    (
      tester,
    ) async {
      await launch(tester);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(6));
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Export letters'), findsOneWidget);
      expect(find.text('Import letters'), findsOneWidget);
      expect(find.text('Version'), findsOneWidget);

      await tester.tap(find.text('Privacy & data'));
      await tester.pumpAndSettle();

      expect(find.text('Sealed messages stay on this device'), findsOneWidget);
    },
  );
}
