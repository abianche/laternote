import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:laternote/app/routes.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/ui/quilt_patch.dart';
import 'package:laternote/features/messages/application/inbox.dart';
import 'package:laternote/features/messages/data/available_message.dart';
import 'package:laternote/features/messages/data/inbox_grouping_repository.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/presentation/inbox_list.dart';
import 'package:laternote/features/messages/presentation/large_letter.dart';
import 'package:laternote/features/messages/presentation/memory_quilt.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/notifications/presentation/ready_notification_text.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:laternote/l10n/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_inbox_grouping_repository.dart';
import '../../notifications/fake_local_notifications_repository.dart';
import '../fake_messages_repository.dart';

void main() {
  late FakeMessagesRepository repository;
  late FakeInboxGroupingRepository grouping;

  Future<void> pump(
    WidgetTester tester, {
    List<Override> extra = const [],
    Locale? locale,
    ThemeData? theme,
  }) => tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        messagesRepositoryProvider.overrideWithValue(repository),
        inboxGroupingRepositoryProvider.overrideWithValue(grouping),
        localNotificationsRepositoryProvider.overrideWithValue(
          FakeLocalNotificationsRepository(),
        ),
        readyNotificationTextProvider.overrideWithValue(
          (title: 'Ready', body: 'Tap', channelName: 'Ready'),
        ),
        ...extra,
      ],
      child: MaterialApp.router(
        locale: locale,
        theme: theme,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const Scaffold(body: InboxList()),
            ),
            GoRoute(
              path: '/messages/:id',
              builder: (_, state) =>
                  Text('Opened ${state.pathParameters['id']}'),
            ),
            GoRoute(
              path: Routes.openedCapsule(':id'),
              builder: (_, state) =>
                  Text('Capsule ${state.pathParameters['id']}'),
            ),
          ],
        ),
      ),
    ),
  );

  // The test font is much wider than the app's.
  setUpAll(
    () => (FontLoader(
      'Fredoka',
    )..addFont(rootBundle.load('assets/fonts/Fredoka.ttf'))).load(),
  );

  setUp(() {
    repository = FakeMessagesRepository();
    grouping = FakeInboxGroupingRepository();
  });

  testWidgets('shows progress while loading', (tester) async {
    await pump(
      tester,
      extra: [
        availableMessagesProvider.overrideWith(
          (_) => Completer<List<InboxItem>>().future,
        ),
      ],
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Loading your inbox…'), findsOneWidget);
  });

  testWidgets('an empty inbox explains when messages arrive', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('Nothing has opened yet'), findsOneWidget);
  });

  testWidgets('lists new messages before read ones, dates only', (
    tester,
  ) async {
    repository.available.addAll([
      released('read', openedAt: DateTime(2030, 1, 5)),
      AvailableMessage(
        id: 'new',
        body: 'secret text',
        scheduledFor: DateTime(2030, 3, 1, 9),
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029, 7, 4),
        openedAt: null,
      ),
    ]);
    await pump(tester);
    await tester.pumpAndSettle();

    final newHeader = tester.getTopLeft(find.text('A letter for you')).dy;
    final readHeader = tester.getTopLeft(find.text('Read')).dy;
    final newItem = tester.getTopLeft(find.text('Arrived Mar 1, 2030')).dy;
    final readItem = tester.getTopLeft(find.byType(QuiltPatch)).dy;
    expect(newHeader, lessThan(newItem));
    expect(newItem, lessThan(readHeader));
    expect(readHeader, lessThan(readItem));
    expect(find.text('Written on Jul 4, 2029'), findsOneWidget);
    expect(find.textContaining('secret'), findsNothing);
    expect(find.textContaining('Body of'), findsNothing);
  });

  testWidgets('only read messages show no New section', (tester) async {
    repository.available.add(released('read', openedAt: DateTime(2030, 1, 5)));
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.byType(LargeLetter), findsNothing);
    expect(find.text('New'), findsNothing);
    expect(find.text('Read'), findsOneWidget);
  });

  testWidgets('a letter opened when chosen says Opened, not Arrived', (
    tester,
  ) async {
    repository.available.add(
      AvailableMessage(
        id: 'chosen',
        body: 'secret text',
        scheduledFor: DateTime(2030, 3, 1, 9),
        openWhen: 'Open when you feel sad',
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029, 7, 4),
        openedAt: null,
      ),
    );
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('Opened Mar 1, 2030'), findsOneWidget);
    expect(find.textContaining('Arrived'), findsNothing);
    expect(find.textContaining('feel sad'), findsNothing);
  });

  testWidgets('tapping a message opens it', (tester) async {
    repository.available.add(released('m1'));
    await pump(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Arrived Jan 1, 2030'));
    await tester.pumpAndSettle();

    expect(find.text('Opened m1'), findsOneWidget);
  });

  testWidgets('only the newest new message is large, once', (tester) async {
    repository.available.addAll([
      released('newest', sender: 'Ada'),
      released('older', sender: 'Bob'),
    ]);
    await pump(tester);
    await tester.pumpAndSettle();

    final large = find.byType(LargeLetter);
    expect(large, findsOneWidget);
    expect(find.textContaining('Ada'), findsOneWidget);
    expect(
      find.descendant(of: large, matching: find.textContaining('Ada')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: large, matching: find.textContaining('Bob')),
      findsNothing,
    );
    expect(find.text('New'), findsOneWidget);
    expect(find.textContaining('Bob'), findsOneWidget);
  });

  testWidgets('a new capsule can be the large one', (tester) async {
    const party = (id: 'party', name: 'Party');
    repository.available.addAll([
      released('a', sender: 'Ada', capsule: party),
      released('b', sender: 'Bob', capsule: party),
    ]);
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('2 letters'), findsOneWidget);
    expect(find.textContaining('Ada'), findsNothing);
    await tester.tap(find.text('Party'));
    await tester.pumpAndSettle();
    expect(find.text('Capsule party'), findsOneWidget);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('the large message opens with a screen reader and fits large '
        'text, $locale', (tester) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final l10n = lookupAppLocalizations(locale);
      repository.available.add(released('m1'));
      await pump(tester, locale: locale, theme: appTheme);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final letter = find.semantics.byLabel(RegExp('^${l10n.inboxForYou}\n'));
      expect(letter, isSemantics(isButton: true, hasTapAction: true));
      tester.semantics.tap(letter);
      await tester.pumpAndSettle();
      expect(find.text('Opened m1'), findsOneWidget);
      semantics.dispose();
    });
  }

  testWidgets('an error offers retry', (tester) async {
    repository.error = const UnexpectedError();
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text(AppLocalizationsEn().errorUnexpected), findsOneWidget);

    repository.error = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nothing has opened yet'), findsOneWidget);
  });

  group('quilt', () {
    AvailableMessage read(
      String id, {
      required DateTime written,
      DateTime? opened,
      String? place,
      Uint8List? image,
      Uint8List? audio,
    }) => AvailableMessage(
      id: id,
      body: 'Body of $id\nMore',
      scheduledFor: opened ?? DateTime(2030, 1, 1, 9),
      timezone: 'Europe/Rome',
      createdAt: written,
      openedAt: opened ?? DateTime(2030, 1, 1, 9),
      place: place,
      image: image,
      audio: audio,
    );

    /// The patch of letter or capsule [id].
    Finder patch(String id) => find.byKey(ValueKey(id));

    QuiltFabric fabricOf(WidgetTester tester, String id) => tester
        .widget<QuiltPatch>(
          find.descendant(of: patch(id), matching: find.byType(QuiltPatch)),
        )
        .fabric;

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    /// Picks [name] from the menu on the "Read" line.
    Future<void> choose(WidgetTester tester, String name) async {
      await tap(tester, find.byType(GroupingChoice));
      await tap(
        tester,
        find.widgetWithText(CheckedPopupMenuItem<InboxGrouping>, name),
      );
    }

    setUp(
      () => repository.available.addAll([
        read('this', written: DateTime(2030, 1, 2), place: 'Rome'),
        read(
          'last',
          written: DateTime(2029, 4, 3),
          image: Uint8List(1),
          audio: Uint8List(1),
        ),
        read('last2', written: DateTime(2029, 5, 3), place: 'rome'),
      ]),
    );

    testWidgets('has every letter by year written, with nothing to open', (
      tester,
    ) async {
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.text('2030'), findsOneWidget);
      expect(find.text('1 letter'), findsOneWidget);
      expect(find.text('2029'), findsOneWidget);
      expect(find.text('2 letters'), findsOneWidget);
      expect(find.byType(QuiltPatch), findsNWidgets(3));
      expect(find.textContaining('Body of'), findsNothing);
      expect(find.byTooltip('Delete'), findsNothing);
    });

    testWidgets('a patch tells about its letter, one at a time', (
      tester,
    ) async {
      await pump(tester);
      await tester.pumpAndSettle();

      await tap(tester, patch('this'));
      expect(find.text('Written on Jan 2, 2030'), findsOneWidget);
      expect(find.text('Arrived Jan 1, 2030'), findsOneWidget);
      expect(find.text('Rome'), findsOneWidget);
      expect(find.text('Body of this'), findsOneWidget);
      expect(find.textContaining('with a'), findsNothing);

      await tap(tester, patch('last'));
      expect(find.text('Body of this'), findsNothing);
      expect(find.text('Body of last'), findsOneWidget);
      expect(
        find.text('with a photo\nwith a voice message'),
        findsOneWidget,
      );

      await tap(tester, patch('last'));
      expect(find.text('Body of last'), findsNothing);
      expect(repository.getCalls, 0);
    });

    testWidgets('Read again opens the letter', (tester) async {
      await pump(tester);
      await tester.pumpAndSettle();

      await tap(tester, patch('this'));
      await tap(tester, find.text('Read again'));

      expect(find.text('Opened this'), findsOneWidget);
    });

    testWidgets('marks a photo, a voice message and a capsule', (tester) async {
      const party = (id: 'party', name: 'Party');
      repository.available.addAll([
        for (final id in ['a', 'b'])
          released(
            id,
            sender: 'Bob',
            place: 'Turin',
            openedAt: DateTime(2030, 1, 5),
            capsule: party,
          ),
      ]);
      await pump(tester);
      await tester.pumpAndSettle();

      List<IconData?> marks(String id) => [
        for (final icon in tester.widgetList<Icon>(
          find.descendant(of: patch(id), matching: find.byType(Icon)),
        ))
          icon.icon,
      ];
      expect(marks('this'), isEmpty);
      expect(marks('last'), [Icons.image_outlined, Icons.graphic_eq]);
      expect(marks('party'), [Icons.favorite_border]);
      expect(find.byType(QuiltPatch), findsNWidgets(4));

      await tap(tester, patch('party'));
      expect(find.text('Party'), findsOneWidget);
      expect(find.text('2 letters'), findsOneWidget);
      expect(find.textContaining('Body of'), findsNothing);
      expect(find.textContaining('Bob'), findsNothing);
      expect(find.text('Turin'), findsNothing);

      await tap(tester, find.text('Read again'));
      expect(find.text('Capsule party'), findsOneWidget);
    });

    for (final (locale, label, readAgain) in [
      (
        const Locale('en'),
        'Written on Apr 3, 2029, with a photo, with a voice message',
        'Read again',
      ),
      (
        const Locale('it'),
        'Scritto il 3 apr 2029, con una foto, con un messaggio vocale',
        'Rileggi',
      ),
    ]) {
      testWidgets('screen readers hear a date and can read again, in $locale', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pump(tester, locale: locale);
        await tester.pumpAndSettle();

        final node = find.semantics.byLabel(label);
        Matcher announced({required bool expanded}) => isSemantics(
          label: label,
          isButton: true,
          hasExpandedState: true,
          isExpanded: expanded,
          hasTapAction: true,
          customActions: [CustomSemanticsAction(label: readAgain)],
        );
        expect(node.evaluate().single, announced(expanded: false));

        tester.semantics.tap(node);
        await tester.pumpAndSettle();
        expect(node.evaluate().single, announced(expanded: true));
        expect(find.text('Body of last'), findsOneWidget);

        tester.semantics.customAction(
          node,
          CustomSemanticsAction(label: readAgain),
        );
        await tester.pumpAndSettle();
        expect(find.text('Opened last'), findsOneWidget);
        semantics.dispose();
      });

      testWidgets('fits a small screen with large text, in $locale', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pump(tester, locale: locale, theme: appTheme);
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(patch('last'), 100);
        await tester.pumpAndSettle();
        final size = tester.getSize(patch('last'));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));

        await tap(tester, patch('last'));
        expect(tester.takeException(), isNull);
        final button = find.text(readAgain);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tap(tester, button);
        expect(find.text('Opened last'), findsOneWidget);
      });
    }

    testWidgets('a group name is a heading with its count', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.text('2029')),
        isSemantics(label: '2029\n2 letters', isHeader: true),
      );
      semantics.dispose();
    });

    testWidgets('switches to places, keeping each fabric, also after a '
        'restart', (tester) async {
      await pump(tester);
      await tester.pumpAndSettle();
      final fabrics = {
        for (final id in ['this', 'last', 'last2']) id: fabricOf(tester, id),
      };

      await choose(tester, 'By place');

      expect(grouping.grouping, InboxGrouping.place);
      expect(find.text('2030'), findsNothing);
      // Both written in Rome; the newest names it.
      expect(find.text('Rome'), findsOneWidget);
      expect(find.text('2 letters'), findsOneWidget);
      expect(find.text('No place'), findsOneWidget);
      fabrics.forEach((id, f) => expect(fabricOf(tester, id), f));

      await tester.pumpWidget(const SizedBox());
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.text('No place'), findsOneWidget);
      fabrics.forEach((id, f) => expect(fabricOf(tester, id), f));
    });

    testWidgets('switches to year opened', (tester) async {
      repository.available.add(
        read('early', written: DateTime(2020), opened: DateTime(2028, 3, 3)),
      );
      await pump(tester);
      await tester.pumpAndSettle();

      await choose(tester, 'By year opened');

      expect(find.text('2030'), findsOneWidget);
      expect(find.text('3 letters'), findsOneWidget);
      expect(find.text('2028'), findsOneWidget);
      expect(find.text('2020'), findsNothing);
    });

    testWidgets('a grouping that cannot be saved still applies, and says so', (
      tester,
    ) async {
      grouping.failSave = true;
      await pump(tester);
      await tester.pumpAndSettle();

      await choose(tester, 'By place');

      expect(find.text('No place'), findsOneWidget);
      expect(find.text(AppLocalizationsEn().errorUnexpected), findsOneWidget);
    });

    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      final names = {
        InboxGrouping.yearWritten: l10n.inboxGroupingYearWritten,
        InboxGrouping.yearOpened: l10n.inboxGroupingYearOpened,
        InboxGrouping.place: l10n.inboxGroupingPlace,
      };

      testWidgets('every grouping takes one line on a phone, in $locale', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        for (final MapEntry(key: way, value: name) in names.entries) {
          grouping.grouping = way;
          await tester.pumpWidget(const SizedBox());
          await pump(tester, locale: locale, theme: appTheme);
          await tester.pumpAndSettle();

          final header = tester.getRect(find.text(l10n.inboxReadHeader));
          final control = tester.getRect(find.byType(GroupingChoice));
          expect(find.text(name), findsOneWidget);
          expect(control.height, 48);
          expect(control.left, greaterThan(header.right));
          expect(control.top, lessThan(header.center.dy));
          expect(control.bottom, greaterThan(header.center.dy));
        }
      });

      for (final (mode, theme) in [
        ('light', appTheme),
        ('dark', appDarkTheme),
      ]) {
        testWidgets('large text puts the control below Read and the menu '
            'fits, in $locale, $mode', (tester) async {
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pump(tester, locale: locale, theme: theme);
          await tester.pumpAndSettle();

          final control = tester.getRect(find.byType(GroupingChoice));
          expect(
            control.top,
            greaterThanOrEqualTo(
              tester.getRect(find.text(l10n.inboxReadHeader)).bottom,
            ),
          );
          expect(control.right, lessThanOrEqualTo(320));

          await tap(tester, find.byType(GroupingChoice));
          for (final item
              in find.byType(CheckedPopupMenuItem<InboxGrouping>).evaluate()) {
            expect(item.size!.height, greaterThanOrEqualTo(48));
          }
          final place = find.widgetWithText(
            CheckedPopupMenuItem<InboxGrouping>,
            l10n.inboxGroupingPlace,
          );
          await tester.ensureVisible(place);
          await tester.pumpAndSettle();
          await tap(tester, place);
          expect(tester.takeException(), isNull);
          expect(grouping.grouping, InboxGrouping.place);
        });
      }

      testWidgets('screen readers hear what the control is for and the '
          'current choice, in $locale', (tester) async {
        final semantics = tester.ensureSemantics();
        await pump(tester, locale: locale);
        await tester.pumpAndSettle();

        final control = find.semantics.byLabel(l10n.inboxGroupingLabel);
        Matcher announced(InboxGrouping current) => isSemantics(
          label: l10n.inboxGroupingLabel,
          value: names[current],
          isButton: true,
          hasTapAction: true,
        );
        expect(
          control.evaluate().single,
          announced(InboxGrouping.yearWritten),
        );

        tester.semantics.tap(control);
        await tester.pumpAndSettle();
        for (final MapEntry(key: way, value: name) in names.entries) {
          expect(
            tester.getSemantics(
              find.widgetWithText(CheckedPopupMenuItem<InboxGrouping>, name),
            ),
            isSemantics(
              hasCheckedState: true,
              isChecked: way == InboxGrouping.yearWritten,
              hasTapAction: true,
            ),
          );
        }

        tester.semantics.tap(find.semantics.byLabel(l10n.inboxGroupingPlace));
        await tester.pumpAndSettle();
        expect(control.evaluate().single, announced(InboxGrouping.place));
        semantics.dispose();
      });
    }

    testWidgets('with animations off the menu opens and closes at once', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pump(tester);
      await tester.pumpAndSettle();
      final items = find.byType(CheckedPopupMenuItem<InboxGrouping>);

      await tester.tap(find.byType(GroupingChoice));
      await tester.pump();
      await tester.pump();
      expect(items, findsNWidgets(3));
      final opened = tester.getRect(items.last);
      await tester.pumpAndSettle();
      expect(tester.getRect(items.last), opened);

      await tester.tap(items.last);
      await tester.pump();
      await tester.pump();
      expect(items, findsNothing);
    });

    testWidgets('500 letters build only the patches near the screen', (
      tester,
    ) async {
      repository.available
        ..clear()
        ..addAll([
          for (var i = 0; i < 500; i++)
            // A place each, so by place every letter has its own group.
            released(
              'r$i',
              openedAt: DateTime(2030, 1, 5),
              image: Uint8List(1),
              place: 'Place $i',
            ),
        ]);
      await pump(tester);
      await tester.pumpAndSettle();

      int built() =>
          find.byType(QuiltPatch, skipOffstage: false).evaluate().length;
      expect(find.text('500 letters'), findsOneWidget);
      // 13 to a strip on the 800 wide test screen.
      expect(built(), inExclusiveRange(1, 250));
      await choose(tester, 'By place');
      expect(built(), inExclusiveRange(1, 50));
      expect(repository.getCalls, 0);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('scrolling leaves the patches already built alone', (
      tester,
    ) async {
      repository.available.addAll([
        for (var i = 0; i < 500; i++)
          released('r$i', openedAt: DateTime(2030, 1, 5)),
      ]);
      await pump(tester);
      await tester.pumpAndSettle();
      Set<Widget> built() => tester.widgetList(find.byType(QuiltPatch)).toSet();
      final before = built();

      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      position.jumpTo(3);
      await tester.pump();

      expect(position.pixels, 3);
      expect(built().intersection(before), hasLength(before.length));
    });

    testWidgets('screen readers go from the chosen patch to its details', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);
      await tester.pumpAndSettle();
      // The first of its strip.
      await tap(tester, patch('last2'));

      final labels = [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          node.label,
      ];
      final patchAt = labels.indexOf('Written on May 3, 2029');
      final textAt = labels.indexWhere((l) => l.contains('Body of last2'));
      final againAt = labels.indexOf('Read again');
      final nextAt = labels.indexWhere(
        (l) => l.startsWith('Written on Apr 3, 2029'),
      );
      expect(patchAt, isNonNegative);
      expect(textAt, greaterThan(patchAt));
      expect(againAt, greaterThan(textAt));
      expect(nextAt, greaterThan(againAt));
      semantics.dispose();
    });

    testWidgets('details that close above keep the tapped patch in place, and '
        'new ones are scrolled into view', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      repository.available
        ..clear()
        ..addAll([
          for (var i = 0; i < 200; i++)
            read('r$i', written: DateTime(2029, 12, 31 - i)),
        ]);
      await pump(tester, theme: appTheme);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(InboxList), const Offset(0, -600));
      await tester.pumpAndSettle();

      Finder visibleAt(double y) => find.byWidgetPredicate((w) {
        if (w is! QuiltPatch) return false;
        final box = tester.getRect(find.byWidget(w));
        return box.left < 60 && box.top <= y && box.bottom > y;
      });
      await tap(tester, visibleAt(150));
      final next = visibleAt(560);
      final before = tester.getTopLeft(next).dy;
      await tester.tap(next);
      await tester.pump();
      final row = find.byWidgetPredicate(
        (w) => w is QuiltPatch && w.lifted,
      );
      expect(tester.getTopLeft(row).dy, closeTo(before, 12));

      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text('Read again')).bottom,
        lessThanOrEqualTo(640),
      );
      expect(tester.getRect(row).top, greaterThanOrEqualTo(0));
    });

    testWidgets('with animations off a patch lifts at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pump(tester);
      await tester.pumpAndSettle();

      await tester.tap(patch('this'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Body of this'), findsOneWidget);
      double scale() => tester
          .widget<ScaleTransition>(
            find.descendant(
              of: patch('this'),
              matching: find.byType(ScaleTransition),
            ),
          )
          .scale
          .value;
      expect(scale(), greaterThan(1));
      final lifted = scale();
      await tester.pumpAndSettle();
      expect(scale(), lifted);
    });
  });

  testWidgets('a received letter shows its sender, never its place', (
    tester,
  ) async {
    repository.available.addAll([
      released('gift', sender: 'Alessio', place: 'Turin'),
      released('mine'),
    ]);
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('From Alessio, written on Jun 1, 2029'), findsOneWidget);
    expect(find.text('Written on Jun 1, 2029'), findsOneWidget);
    expect(find.textContaining('Turin'), findsNothing);
  });
}
