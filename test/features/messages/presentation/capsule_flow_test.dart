import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/router.dart';
import 'package:laternote/app/routes.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/ui/quilt_patch.dart';
import 'package:laternote/features/app_lock/application/app_lock.dart';
import 'package:laternote/features/app_lock/data/app_lock_repository.dart';
import 'package:laternote/features/backup/data/backup_folder_repository.dart';
import 'package:laternote/features/messages/application/guest_capsule.dart';
import 'package:laternote/features/messages/application/guest_mode.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/data/inbox_grouping_repository.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/data/scheduled_message.dart';
import 'package:laternote/features/messages/presentation/message_screen.dart';
import 'package:laternote/features/messages/presentation/opened_capsule_screen.dart';
import 'package:laternote/features/messages/presentation/seal_panel.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/tutorial/data/tutorial_repository.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:laternote/l10n/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';

import '../../backup/fake_backup_folder_host.dart';
import '../../../core/ui/sew.dart';
import '../../app_lock/fake_app_lock_repository.dart';
import '../../notifications/fake_local_notifications_repository.dart';
import '../../tutorial/fake_tutorial_repository.dart';
import '../fake_inbox_grouping_repository.dart';
import '../fake_messages_repository.dart';

void main() {
  const wedding = (id: 'wedding', name: 'Wedding');
  final now = DateTime(2030, 1, 1, 20);
  late FakeMessagesRepository messages;
  late FakeAppLockRepository appLock;
  late ProviderContainer container;

  Future<void> launch(WidgetTester tester) async {
    final notifications = FakeLocalNotificationsRepository();
    addTearDown(notifications.close);
    container = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [
        clockProvider.overrideWithValue(() => now),
        messagesRepositoryProvider.overrideWithValue(messages),
        appLockRepositoryProvider.overrideWithValue(appLock),
        localNotificationsRepositoryProvider.overrideWithValue(notifications),
        backupFolderRepositoryProvider.overrideWithValue(
          BackupFolderRepository(
            FakeBackupFolderHost(),
            const FlutterSecureStorage(),
          ),
        ),
        inboxGroupingRepositoryProvider.overrideWithValue(
          FakeInboxGroupingRepository(),
        ),
        tutorialRepositoryProvider.overrideWithValue(
          FakeTutorialRepository(seen: true, hintDismissed: true),
        ),
        deviceTimezoneProvider.overrideWithValue(
          const AsyncData('Europe/Rome'),
        ),
      ],
    );
    await container.read(appLockProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: container.read(routerProvider),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// From home, starts a capsule that opens when the owner chooses.
  Future<void> start(WidgetTester tester) async {
    await tap(tester, find.byTooltip('Guest-book capsule'));
    await tester.enterText(find.byType(TextFormField).first, 'Wedding');
    await tap(tester, find.text('When I choose'));
    await tester.enterText(
      find.byType(TextFormField).last,
      'On our anniversary',
    );
    await tap(tester, find.text('Start the capsule'));
  }

  Future<void> write(WidgetTester tester, String body, String sender) async {
    await tap(tester, find.text('Write a letter'));
    await tester.enterText(find.byType(TextFormField).first, body);
    await tester.enterText(find.byType(TextFormField).last, sender);
    await tap(tester, find.text('Done'));
  }

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    messages = FakeMessagesRepository();
    appLock = FakeAppLockRepository();
  });

  for (final (locale, tooltip, hint) in [
    ('en', 'Guest-book capsule', 'A special day'),
    ('it', 'Capsula degli ospiti', 'Un giorno speciale'),
  ]) {
    testWidgets('the capsule name has a generic placeholder in $locale', (
      tester,
    ) async {
      tester.platformDispatcher.localesTestValue = [Locale(locale)];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await launch(tester);
      await tap(tester, find.byTooltip(tooltip));
      await tap(tester, find.byType(TextFormField).first);

      expect(find.text(hint), findsOneWidget);
    });
  }

  testWidgets('a capsule gets its date from the tape measure screen', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, find.byTooltip('Guest-book capsule'));
    await tester.enterText(find.byType(TextFormField).first, 'Wedding');
    await tap(tester, find.text('Pick a date and time'));
    await tap(tester, find.text('5 years'));
    await tap(tester, find.text('Evening'));
    await tap(tester, find.text('Done'));
    await tap(tester, find.text('Start the capsule'));

    expect(
      container.read(guestCapsuleProvider).requireValue!.opening.deliverAt,
      DateTime(2035, 1, 1, 21),
    );
  });

  testWidgets('guests write in turn, then all is sealed as one row', (
    tester,
  ) async {
    await launch(tester);
    await start(tester);
    expect(find.text('Hand the phone to the first guest.'), findsOneWidget);

    await write(tester, 'Be happy', 'Bob');
    await write(tester, 'Congratulations', 'Eve');
    expect(find.text('2 letters so far'), findsOneWidget);

    await tap(tester, find.text('End guest mode'));
    // The page's button under the dialog has the same label.
    await tap(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('End guest mode'),
      ),
    );
    expect(find.textContaining('2 letters will be sealed'), findsOneWidget);
    await sew(tester, 0.9);
    expect(messages.upcoming, isEmpty);
    await sew(tester);
    // The backup folder is offered, as after any seal.
    await tap(tester, find.text('Ask me later'));

    expect(messages.upcoming.map((m) => m.sender), ['Bob', 'Eve']);
    expect(find.text('Wedding'), findsOneWidget);
    expect(find.text('On our anniversary'), findsOneWidget);
    await tap(tester, find.text('Wedding'));
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Give'), findsNothing);
    expect(find.textContaining('Bob'), findsNothing);
  });

  /// On the owner's page of a capsule with one letter.
  Future<void> ownerPage(WidgetTester tester) async {
    await launch(tester);
    await start(tester);
    await write(tester, 'Be happy', 'Bob');
    container.read(guestModeProvider.notifier).leave();
    await tester.pumpAndSettle();
  }

  testWidgets('a capsule with no letters cannot be sewn', (tester) async {
    await launch(tester);
    await start(tester);
    container.read(guestModeProvider.notifier).leave();
    await tester.pumpAndSettle();

    expect(find.textContaining('Once sealed, nobody'), findsOneWidget);
    await sew(tester);
    expect(container.read(guestCapsuleProvider).requireValue, isNotNull);
    expect(messages.upcoming, isEmpty);
  });

  testWidgets('a capsule that fails to seal says why and can be sewn again', (
    tester,
  ) async {
    messages.error = const UnexpectedError();
    await ownerPage(tester);
    await sew(tester);
    expect(
      find
          .descendant(
            of: find.byType(SealPanel),
            matching: find.text(AppLocalizationsEn().errorUnexpected),
          )
          .hitTestable(),
      findsOneWidget,
    );
    expect(messages.upcoming, isEmpty);

    messages.error = null;
    await sew(tester);
    expect(messages.upcoming, hasLength(1));
  });

  testWidgets('the needle of a capsule is in reach on a small screen', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 480);
    addTearDown(tester.view.reset);
    await ownerPage(tester);

    expect(sewingStrip.hitTestable(), findsOneWidget);
    await sew(tester);
    expect(messages.upcoming, hasLength(1));
  });

  testWidgets('back is off while a capsule is sealing', (tester) async {
    final sealing = messages.sealCapsuleGate = Completer<void>();
    await ownerPage(tester);
    await sew(tester);
    expect(find.text('Sealing the capsule'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Sealing the capsule'), findsOneWidget);
    expect(find.text('Discard the capsule').hitTestable(), findsNothing);

    sealing.complete();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Ask me later'));
    expect(find.text('Inbox'), findsOneWidget);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('a screen reader seals a capsule at 2x text size, $locale', (
      tester,
    ) async {
      // The backup folder was already offered for the last time.
      FlutterSecureStorage.setMockInitialValues({'backup_offer_seals': '5'});
      await ownerPage(tester);
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 640);
      tester.platformDispatcher
        ..localesTestValue = [locale]
        ..textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpAndSettle();
      expect(sewingStrip.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);

      tester.semantics.performAction(
        find.semantics.byLabel(lookupAppLocalizations(locale).capsuleSeal),
        SemanticsAction.tap,
      );
      await tester.pumpAndSettle();
      expect(messages.upcoming, hasLength(1));
    });
  }

  testWidgets('the next guest sees nothing of the letter before', (
    tester,
  ) async {
    await launch(tester);
    await start(tester);
    await write(tester, 'My secret', 'Bob');

    expect(find.textContaining('secret'), findsNothing);
    expect(find.textContaining('Bob'), findsNothing);
    await tap(tester, find.text('Write a letter'));
    expect(find.textContaining('secret'), findsNothing);
    expect(find.textContaining('Bob'), findsNothing);
    for (final field in tester.widgetList<EditableText>(
      find.byType(EditableText),
    )) {
      expect(field.controller.text, isEmpty);
    }
  });

  testWidgets('a letter without a name is not added', (tester) async {
    await launch(tester);
    await start(tester);
    await write(tester, 'Hi', '');

    expect(find.text('Write who the letter is from.'), findsOneWidget);
    expect(
      container.read(guestCapsuleProvider).requireValue!.letters,
      isEmpty,
    );
  });

  testWidgets('a guest can drop their letter, once confirmed', (tester) async {
    await launch(tester);
    await start(tester);
    await tap(tester, find.text('Write a letter'));
    await tester.enterText(find.byType(TextFormField).first, 'Never mind');
    await tap(tester, find.byTooltip('Cancel'));
    await tap(tester, find.text('Keep'));
    expect(find.text('Never mind'), findsOneWidget);

    await tap(tester, find.byTooltip('Cancel'));
    await tap(tester, find.text('Discard'));
    expect(find.text('No letters yet'), findsOneWidget);
  });

  testWidgets('back does not leave guest mode by itself', (tester) async {
    await launch(tester);
    await start(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('End guest mode?'), findsOneWidget);
    await tap(tester, find.text('Cancel'));

    expect(container.read(guestModeProvider), isTrue);
    expect(find.text('Write a letter'), findsOneWidget);
    expect(find.text('Inbox'), findsNothing);
  });

  testWidgets('with the app lock on, only the owner can leave', (tester) async {
    appLock.enabled = true;
    await launch(tester);
    await container.read(appLockProvider.notifier).unlock((
      title: '',
      reason: 'launch',
    ));
    await start(tester);

    appLock.result = UnlockResult.cancelled;
    await tap(tester, find.text('End guest mode'));
    expect(container.read(guestModeProvider), isTrue);

    appLock.result = UnlockResult.unlocked;
    await tap(tester, find.text('End guest mode'));
    expect(container.read(guestModeProvider), isFalse);
    expect(find.text('Hand the phone to guests'), findsOneWidget);
  });

  testWidgets('home marks a capsule in progress and resumes it', (
    tester,
  ) async {
    await launch(tester);
    await start(tester);
    await write(tester, 'Be happy', 'Bob');

    await launch(tester);
    await tap(
      tester,
      find.byTooltip('Guest-book capsule, collecting letters'),
    );
    expect(find.text('1 letter so far'), findsOneWidget);
    expect(find.textContaining('Bob'), findsNothing);

    await tap(tester, find.text('Hand the phone to guests'));
    expect(find.text('Write a letter'), findsOneWidget);
  });

  testWidgets('discarding asks first, then deletes the letters', (
    tester,
  ) async {
    await launch(tester);
    await start(tester);
    await write(tester, 'Be happy', 'Bob');
    container.read(guestModeProvider.notifier).leave();
    await tester.pumpAndSettle();

    await tap(tester, find.text('Discard the capsule'));
    await tap(tester, find.widgetWithText(TextButton, 'Discard the capsule'));

    expect(container.read(guestCapsuleProvider).requireValue, isNull);
    expect(find.text('Inbox'), findsOneWidget);
  });

  testWidgets('a capsule that cannot be read can be discarded', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({'capsule_draft': 'broken'});
    await launch(tester);
    await tap(tester, find.byTooltip('Guest-book capsule'));
    expect(find.text('Retry'), findsOneWidget);

    await tap(tester, find.text('Discard the capsule'));
    await tap(tester, find.text('Discard the capsule').last);
    expect(await const FlutterSecureStorage().readAll(), isEmpty);
  });

  group('a sealed capsule', () {
    void sealed(String id, String sender) => messages.upcoming.add(
      ScheduledMessage(
        id: id,
        scheduledFor: null,
        openWhen: 'On our anniversary',
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029),
        sender: sender,
        capsule: wedding,
      ),
    );

    testWidgets('opens together, and each letter leads back to it', (
      tester,
    ) async {
      sealed('a', 'Bob');
      sealed('b', 'Eve');
      await launch(tester);
      container.read(routerProvider).go(Routes.sealed);
      await tester.pumpAndSettle();

      await tap(tester, find.text('Wedding'));
      await tap(tester, find.text('Open now'));

      expect(find.byType(OpenedCapsuleScreen), findsOneWidget);
      expect(find.text('From Bob'), findsOneWidget);
      expect(find.text('From Eve'), findsOneWidget);
      expect(messages.available.every((m) => m.openedAt != null), isTrue);

      await tap(tester, find.text('From Eve'));
      expect(find.byType(MessageScreen), findsOneWidget);
      expect(find.text('Body of b'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('From Bob'), findsOneWidget);
    });

    testWidgets('is deleted whole after confirming', (tester) async {
      sealed('a', 'Bob');
      sealed('b', 'Eve');
      await launch(tester);
      container.read(routerProvider).go(Routes.sealed);
      await tester.pumpAndSettle();

      await tap(tester, find.text('Wedding'));
      await tap(tester, find.text('Delete'));
      expect(find.textContaining('Its 2 letters'), findsOneWidget);
      await tap(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Delete'),
        ),
      );

      expect(messages.upcoming, isEmpty);
      expect(find.text('Capsule deleted.'), findsOneWidget);
    });
  });

  testWidgets('a ready capsule is one new row, then one read row', (
    tester,
  ) async {
    messages.available.addAll([
      released('a', sender: 'Bob', capsule: wedding),
      released('b', sender: 'Eve', capsule: wedding),
    ]);
    await launch(tester);
    expect(find.text('2 letters'), findsOneWidget);
    expect(find.textContaining('Bob'), findsNothing);

    await tap(tester, find.text('Wedding'));
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('New'), findsNothing);
    // One patch; its details never say who wrote in it.
    await tap(tester, find.byType(QuiltPatch));
    expect(find.text('Wedding'), findsOneWidget);
    expect(find.textContaining('Bob'), findsNothing);
    // On the group's header and on the capsule.
    expect(find.text('2 letters'), findsNWidgets(2));
    expect(find.byTooltip('Delete'), findsNothing);

    await tap(tester, find.text('Read again'));
    // Back from it, the patch is still chosen.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Read again'));
    await tap(tester, find.text('From Bob'));
    await tap(tester, find.byTooltip('Delete'));
    await tap(tester, find.text('Delete'));

    // Back home, the capsule keeps its other letter.
    expect(messages.available.single.id, 'b');
    await tap(tester, find.byType(QuiltPatch));
    expect(find.text('Wedding'), findsOneWidget);
    expect(find.text('1 letter'), findsNWidgets(2));
  });
}
