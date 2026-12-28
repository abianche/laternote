import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/router.dart';
import 'package:laternote/app/routes.dart';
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
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/tutorial/data/tutorial_repository.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../backup/fake_backup_folder_host.dart';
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
    await tap(tester, find.widgetWithText(FilledButton, 'Seal the capsule'));
    expect(messages.upcoming, isEmpty);
    await tap(tester, find.widgetWithText(TextButton, 'Seal the capsule'));
    // The backup folder is offered, as after any seal.
    await tap(tester, find.text('Ask me later'));

    expect(messages.upcoming.map((m) => m.sender), ['Bob', 'Eve']);
    expect(find.text('Wedding'), findsOneWidget);
    expect(find.text('On our anniversary'), findsOneWidget);
    expect(find.text('2 letters, tap to open'), findsOneWidget);
    expect(find.textContaining('Bob'), findsNothing);
    expect(find.byTooltip('Give to someone'), findsNothing);
  });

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
      await tap(tester, find.text('Open'));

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

      await tap(tester, find.byTooltip('Delete'));
      expect(find.textContaining('Its 2 letters'), findsOneWidget);
      await tap(tester, find.text('Delete'));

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
