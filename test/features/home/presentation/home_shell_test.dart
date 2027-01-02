import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/ui/fade_out_bottom.dart';
import 'package:laternote/core/ui/hint_arrow.dart';
import 'package:laternote/core/ui/knit_pocket.dart';
import 'package:laternote/core/ui/thread_of_time.dart';
import 'package:laternote/features/home/presentation/home_shell.dart';
import 'package:laternote/features/home/presentation/new_letter_page.dart';
import 'package:laternote/features/messages/data/capsule.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/data/inbox_grouping_repository.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/data/scheduled_message.dart';
import 'package:laternote/features/messages/presentation/envelope_tile.dart';
import 'package:laternote/features/tutorial/data/tutorial_repository.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../messages/fake_inbox_grouping_repository.dart';
import '../../messages/fake_messages_repository.dart';
import '../../tutorial/fake_tutorial_repository.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<void> pump(
    WidgetTester tester,
    HomeShell shell, {
    ThemeData? theme,
    FakeMessagesRepository? messages,
    FakeTutorialRepository? tutorial,
    Locale? locale,
    DateTime Function()? clock,
  }) => tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        messagesRepositoryProvider.overrideWithValue(
          messages ?? FakeMessagesRepository(),
        ),
        if (clock != null) clockProvider.overrideWithValue(clock),
        tutorialRepositoryProvider.overrideWithValue(
          tutorial ?? FakeTutorialRepository(hintDismissed: true),
        ),
        inboxGroupingRepositoryProvider.overrideWithValue(
          FakeInboxGroupingRepository(),
        ),
        deviceTimezoneProvider.overrideWithValue(
          const AsyncData('Europe/Rome'),
        ),
      ],
      child: MaterialApp.router(
        theme: theme,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => shell,
              routes: [
                GoRoute(
                  path: 'compose',
                  builder: (_, _) => const Text('Compose'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  testWidgets('opens on the inbox and switches to sealed messages', (
    tester,
  ) async {
    await pump(tester, const HomeShell());
    await tester.pumpAndSettle();

    expect(find.textContaining('Nothing has opened yet'), findsOneWidget);

    await tester.tap(find.text('Sealed'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nothing sealed yet'), findsOneWidget);
  });

  testWidgets('names both tabs after letters in Italian', (tester) async {
    await pump(tester, const HomeShell(), locale: const Locale('it'));
    await tester.pumpAndSettle();

    expect(find.text('Arrivate'), findsOneWidget);
    expect(find.text('Sigillate'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Arrivate')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Sigillate')), findsOneWidget);
    expect(find.text('In arrivo'), findsNothing);
    expect(find.text('Sigillati'), findsNothing);
  });

  testWidgets('can open on the sealed tab', (tester) async {
    await pump(tester, const HomeShell(initialTab: HomeTab.sealed));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nothing sealed yet'), findsOneWidget);
  });

  testWidgets('builds under the dark theme', (tester) async {
    await pump(tester, const HomeShell(), theme: appDarkTheme);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      Theme.of(tester.element(find.byType(HomeShell))).brightness,
      Brightness.dark,
    );
    expect(find.textContaining('Nothing has opened yet'), findsOneWidget);
  });

  ScheduledMessage sealed(String id, {Capsule? capsule}) => ScheduledMessage(
    id: id,
    scheduledFor: DateTime(2030),
    timezone: 'Europe/Rome',
    createdAt: DateTime(2029),
    capsule: capsule,
  );

  group('a letter whose time comes', () {
    const party = (id: 'party', name: 'Party');
    final opens = DateTime(2030);
    late DateTime now;
    late FakeMessagesRepository messages;

    setUp(() {
      now = opens.subtract(const Duration(hours: 1));
      messages = FakeMessagesRepository()..now = () => now;
    });

    Future<void> open(WidgetTester tester, HomeTab tab) async {
      await pump(
        tester,
        HomeShell(initialTab: tab),
        messages: messages,
        clock: () => now,
      );
      await tester.pumpAndSettle();
      expect(find.text('0 new'), findsOneWidget);
      expect(find.text('1 waiting'), findsOneWidget);
    }

    /// The letter is in the Inbox and no longer in Sealed, still on [tab].
    Future<void> expectArrived(WidgetTester tester, HomeTab tab) async {
      final inbox = find.text('A letter for you');
      final noneSealed = find.textContaining('Nothing sealed yet');
      expect(find.text('1 new'), findsOneWidget);
      expect(find.text('0 waiting'), findsOneWidget);
      final onInbox = tab == HomeTab.inbox;
      expect(inbox, onInbox ? findsOneWidget : findsNothing);
      expect(noneSealed, onInbox ? findsNothing : findsOneWidget);

      await tester.tap(find.text(onInbox ? 'Sealed' : 'Inbox'));
      await tester.pumpAndSettle();
      expect(inbox, onInbox ? findsNothing : findsOneWidget);
      expect(noneSealed, onInbox ? findsOneWidget : findsNothing);
    }

    void leave(WidgetTester tester) => [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);

    void comeBack(WidgetTester tester) => [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);

    for (final tab in HomeTab.values) {
      testWidgets('is in the Inbox on return, on ${tab.name}', (tester) async {
        messages.upcoming.add(sealed('a'));
        await open(tester, tab);

        leave(tester);
        now = opens.add(const Duration(hours: 3));
        comeBack(tester);
        await tester.pumpAndSettle();

        await expectArrived(tester, tab);
      });

      testWidgets('moves while the app is open, on ${tab.name}', (
        tester,
      ) async {
        messages.upcoming.add(sealed('a'));
        await open(tester, tab);

        now = opens;
        await tester.pump(const Duration(hours: 1));
        await tester.pumpAndSettle();

        await expectArrived(tester, tab);
      });

      testWidgets('moves with a pull on ${tab.name}', (tester) async {
        // Not known to the app, so only the pull can find it.
        await pump(
          tester,
          HomeShell(initialTab: tab),
          messages: messages,
          clock: () => now,
        );
        await tester.pumpAndSettle();
        messages.available.add(released('new'));
        messages.upcoming.add(sealed('a'));

        await tester.fling(
          find.byType(TabBarView),
          const Offset(0, 400),
          1000,
        );
        await tester.pumpAndSettle();

        expect(find.text('1 new'), findsOneWidget);
        expect(find.text('1 waiting'), findsOneWidget);
      });

      testWidgets('does not flash the loading state on ${tab.name}', (
        tester,
      ) async {
        messages.upcoming.add(sealed('a'));
        await open(tester, tab);

        final gate = messages.listGate = Completer<void>();
        leave(tester);
        now = opens;
        comeBack(tester);
        await tester.pump();
        await tester.pump();
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('1 waiting'), findsOneWidget);

        gate.complete();
        await tester.pumpAndSettle();
        await expectArrived(tester, tab);
      });
    }

    testWidgets('is followed by the next one', (tester) async {
      messages.upcoming.addAll([
        sealed('a'),
        ScheduledMessage(
          id: 'b',
          scheduledFor: opens.add(const Duration(hours: 1)),
          timezone: 'Europe/Rome',
          createdAt: DateTime(2029),
        ),
      ]);
      await pump(
        tester,
        const HomeShell(),
        messages: messages,
        clock: () => now,
      );
      await tester.pumpAndSettle();

      for (final (fresh, waiting) in [(1, 1), (2, 0)]) {
        now = now.add(const Duration(hours: 1));
        await tester.pump(const Duration(hours: 1));
        await tester.pumpAndSettle();
        expect(find.text('$fresh new'), findsOneWidget);
        expect(find.text('$waiting waiting'), findsOneWidget);
      }
    });

    testWidgets('moves with all of its capsule', (tester) async {
      for (var i = 0; i < 3; i++) {
        messages.upcoming.add(sealed('a$i', capsule: party));
      }
      await open(tester, HomeTab.inbox);

      now = opens;
      await tester.pump(const Duration(hours: 1));
      await tester.pumpAndSettle();

      expect(find.text('Party'), findsOneWidget);
      expect(find.text('1 new'), findsOneWidget);
      expect(find.text('0 waiting'), findsOneWidget);
      expect(messages.upcoming, isEmpty);
    });
  });

  group('the pockets', () {
    KnitPocket pocket(WidgetTester tester, String name) => tester
        .widgetList<KnitPocket>(find.byType(KnitPocket))
        .singleWhere((pocket) => pocket.name == name);

    for (final count in [0, 1, 5, 6]) {
      testWidgets('count $count new and sealed letters', (tester) async {
        final messages = FakeMessagesRepository();
        for (var i = 0; i < count; i++) {
          messages.available.add(released('new$i'));
          messages.upcoming.add(sealed('sealed$i'));
        }
        messages.available.add(released('read', openedAt: DateTime(2030)));
        await pump(tester, const HomeShell(), messages: messages);
        await tester.pumpAndSettle();

        expect(find.text('$count new'), findsOneWidget);
        expect(find.text('$count waiting'), findsOneWidget);
        expect(pocket(tester, 'Inbox').count, count);
        expect(pocket(tester, 'Sealed').count, count);
      });
    }

    testWidgets('count a capsule as one', (tester) async {
      const party = (id: 'party', name: 'Party');
      final messages = FakeMessagesRepository();
      for (var i = 0; i < 3; i++) {
        messages.available.add(released('new$i', capsule: party));
        messages.upcoming.add(sealed('sealed$i', capsule: party));
      }
      messages.upcoming.add(sealed('own'));
      await pump(tester, const HomeShell(), messages: messages);
      await tester.pumpAndSettle();

      expect(find.text('1 new'), findsOneWidget);
      expect(find.text('2 waiting'), findsOneWidget);
    });

    testWidgets('say no count when the lists fail', (tester) async {
      await pump(
        tester,
        const HomeShell(),
        messages: FakeMessagesRepository()..error = const UnexpectedError(),
      );
      await tester.pumpAndSettle();

      expect(find.byType(KnitPocket), findsNWidgets(2));
      expect(pocket(tester, 'Inbox').countText, isNull);
      expect(pocket(tester, 'Sealed').countText, isNull);
    });

    testWidgets('follow a swipe between the lists', (tester) async {
      await pump(tester, const HomeShell());
      await tester.pumpAndSettle();
      expect(pocket(tester, 'Inbox').selected, isTrue);

      await tester.fling(find.byType(TabBarView), const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();

      expect(find.textContaining('Nothing sealed yet'), findsOneWidget);
      expect(pocket(tester, 'Inbox').selected, isFalse);
      expect(pocket(tester, 'Sealed').selected, isTrue);
    });

    for (final (tab, from, to, direction) in [
      (HomeTab.inbox, 'Inbox', 'Sealed', -1.0),
      (HomeTab.sealed, 'Sealed', 'Inbox', 1.0),
    ]) {
      testWidgets('follow the finger past the middle, from $from', (
        tester,
      ) async {
        await pump(tester, HomeShell(initialTab: tab));
        await tester.pumpAndSettle();
        final lists = tester.getRect(find.byType(TabBarView));
        void expectSelected(String name) {
          expect(pocket(tester, from).selected, name == from);
          expect(pocket(tester, to).selected, name == to);
        }

        final gesture = await tester.startGesture(lists.center);
        // The first move only starts the drag.
        await gesture.moveBy(Offset(direction * 30, 0));
        await gesture.moveBy(Offset(direction * lists.width * 0.4, 0));
        await tester.pump();
        expectSelected(from);

        await gesture.moveBy(Offset(direction * lists.width * 0.2, 0));
        await tester.pump();
        expectSelected(to);

        await gesture.moveBy(Offset(-direction * lists.width * 0.3, 0));
        await tester.pump();
        expectSelected(from);

        await gesture.up();
        await tester.pumpAndSettle();
        expectSelected(from);
      });
    }

    testWidgets('are selected at once on a tap', (tester) async {
      await pump(tester, const HomeShell());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sealed'));
      await tester.pump();
      // Until the lists settle, both show and the choice doesn't flip back.
      for (var frame = 0; frame < 5; frame++) {
        expect(pocket(tester, 'Inbox').selected, isFalse);
        expect(pocket(tester, 'Sealed').selected, isTrue);
        expect(tester.hasRunningAnimations, isTrue);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      expect(pocket(tester, 'Sealed').selected, isTrue);
    });

    testWidgets('switch at once with OS animations off', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pump(tester, const HomeShell());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sealed'));
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('Nothing sealed yet'), findsOneWidget);
      expect(find.textContaining('Nothing has opened yet'), findsNothing);
    });

    for (final locale in AppLocalizations.supportedLocales) {
      for (final (size, theme) in [
        (const Size(320, 568), appTheme),
        (const Size(320, 568), appDarkTheme),
        (const Size(360, 400), appTheme),
      ]) {
        testWidgets('work with a screen reader and fit large text, $locale, '
            '$size, ${theme.brightness}', (tester) async {
          final semantics = tester.ensureSemantics();
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final l10n = lookupAppLocalizations(locale);
          await pump(
            tester,
            const HomeShell(),
            theme: theme,
            locale: locale,
            messages: FakeMessagesRepository()
              ..available.addAll([released('a'), released('b')])
              ..upcoming.add(sealed('c')),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

          final inbox = find.semantics.byLabel(
            '${l10n.homeInboxTab}\n${l10n.homeNewCount(2)}',
          );
          final sealedPocket = find.semantics.byLabel(
            '${l10n.homeSealedTab}\n${l10n.homeSealedCount(1)}',
          );
          expect(inbox, isSemantics(isButton: true, isSelected: true));
          expect(sealedPocket, isSemantics(isButton: true, isSelected: false));

          tester.semantics.tap(sealedPocket);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(inbox, isSemantics(isSelected: false));
          expect(sealedPocket, isSemantics(isSelected: true));
          expect(find.text(l10n.sealedToday), findsOneWidget);

          final button = find.semantics.byLabel(l10n.homeNewMessage);
          expect(button, isSemantics(isButton: true, hasTapAction: true));
          tester.semantics.tap(button);
          await tester.pumpAndSettle();
          expect(find.text('Compose'), findsOneWidget);
          semantics.dispose();
        });
      }
    }
  });

  group('the blank page', () {
    final page = find.byType(NewLetterPage);

    FakeMessagesRepository letters(int count) {
      final messages = FakeMessagesRepository();
      for (var i = 0; i < count; i++) {
        messages.available.add(released('new$i'));
        messages.upcoming.add(sealed('sealed$i'));
      }
      return messages;
    }

    for (final tab in HomeTab.values) {
      // On the words, beside an envelope and between the pockets.
      for (final (name, spot) in [
        (
          'its words',
          (Rect page, Rect pocket) => page.topLeft + const Offset(40, 25),
        ),
        (
          'beside an envelope',
          (Rect page, Rect pocket) => pocket.topLeft + const Offset(20, 10),
        ),
        (
          'between the pockets',
          (Rect page, Rect pocket) => page.bottomCenter - const Offset(0, 5),
        ),
      ]) {
        testWidgets('opens compose from $name, on ${tab.name}', (tester) async {
          await pump(
            tester,
            HomeShell(initialTab: tab),
            theme: appTheme,
            messages: letters(1),
          );
          await tester.pumpAndSettle();

          await tester.tapAt(
            spot(
              tester.getRect(page),
              tester.getRect(find.byType(KnitPocket).first),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Compose'), findsOneWidget);
        });
      }
    }

    Future<void> pumpPage(
      WidgetTester tester, {
      HomeTab tab = HomeTab.inbox,
    }) async {
      await pump(
        tester,
        HomeShell(initialTab: tab),
        theme: appTheme,
        messages: letters(1),
      );
      await tester.pumpAndSettle();
    }

    Offset words(WidgetTester tester) =>
        tester.getTopLeft(page) + const Offset(200, 25);

    for (final tab in HomeTab.values) {
      testWidgets('opens compose on a swipe up, on ${tab.name}', (
        tester,
      ) async {
        await pumpPage(tester, tab: tab);
        await tester.flingFrom(words(tester), const Offset(0, -60), 1000);
        await tester.pumpAndSettle();

        expect(find.text('Compose'), findsOneWidget);
      });
    }

    testWidgets('opens compose on a swipe up between the pockets', (
      tester,
    ) async {
      await pumpPage(tester);
      await tester.flingFrom(
        tester.getRect(page).bottomCenter - const Offset(0, 5),
        const Offset(0, -60),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.text('Compose'), findsOneWidget);
    });

    testWidgets('opens compose on a long slow pull', (tester) async {
      await pumpPage(tester);
      await tester.timedDragFrom(
        words(tester),
        const Offset(0, -80),
        const Duration(seconds: 2),
      );
      await tester.pumpAndSettle();

      expect(find.text('Compose'), findsOneWidget);
    });

    for (final (name, offset, duration) in const [
      ('a short slow drag', Offset(0, -30), Duration(seconds: 1)),
      ('a swipe down', Offset(0, 60), Duration(milliseconds: 60)),
      ('a sideways swipe', Offset(-150, 0), Duration(milliseconds: 100)),
      (
        'a sideways swipe drifting up',
        Offset(-150, -60),
        Duration(milliseconds: 100),
      ),
    ]) {
      testWidgets('stays put on $name', (tester) async {
        await pumpPage(tester);
        await tester.timedDragFrom(words(tester), offset, duration);
        await tester.pumpAndSettle();

        expect(find.text('Compose'), findsNothing);
      });
    }

    testWidgets('stays put when pulled up and flicked back down', (
      tester,
    ) async {
      await pumpPage(tester);
      final gesture = await tester.startGesture(words(tester));
      var time = Duration.zero;
      for (final dy in [-40.0, -40.0, -40.0, 15.0, 15.0, 15.0, 15.0]) {
        time += const Duration(milliseconds: 10);
        await gesture.moveBy(Offset(0, dy), timeStamp: time);
      }
      await gesture.up(timeStamp: time);
      await tester.pumpAndSettle();

      expect(find.text('Compose'), findsNothing);
    });

    testWidgets('leaves a swipe up from a pocket or envelope alone', (
      tester,
    ) async {
      await pumpPage(tester);
      final pocket = tester.getRect(find.byType(KnitPocket).last);
      for (final start in [
        pocket.center,
        pocket.topCenter + const Offset(0, 14),
      ]) {
        await tester.flingFrom(start, const Offset(0, -60), 1000);
        await tester.pumpAndSettle();
        expect(find.text('Compose'), findsNothing);
      }
    });

    testWidgets('opens once for each swipe or tap', (tester) async {
      var opened = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Center(
            child: SizedBox(
              height: 100,
              child: NewLetterPage(onOpen: () => opened++),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.fling(page, const Offset(0, -200), 1000);
      await tester.pumpAndSettle();
      expect(opened, 1);

      await tester.tap(page);
      await tester.pumpAndSettle();
      expect(opened, 2);
    });

    testWidgets('leaves an envelope to its pocket', (tester) async {
      await pump(
        tester,
        const HomeShell(),
        theme: appTheme,
        messages: letters(1),
      );
      await tester.pumpAndSettle();
      final pocket = tester.getRect(find.byType(KnitPocket).last);
      await tester.tapAt(pocket.topCenter + const Offset(0, 14));
      await tester.pumpAndSettle();

      expect(find.text('Compose'), findsNothing);
      expect(find.text('Next to open'), findsOneWidget);
    });

    for (final locale in AppLocalizations.supportedLocales) {
      for (final size in const [Size(320, 568), Size(360, 400)]) {
        for (final count in [0, 1, 5]) {
          testWidgets(
            'shows its words above $count envelopes, $locale, $size',
            (
              tester,
            ) async {
              tester.view.physicalSize = size;
              tester.view.devicePixelRatio = 1;
              addTearDown(tester.view.reset);
              await pump(
                tester,
                const HomeShell(),
                theme: appTheme,
                locale: locale,
                messages: letters(count),
              );
              await tester.pumpAndSettle();

              final words = tester.getRect(
                find.text(lookupAppLocalizations(locale).composeBodyHint),
              );
              // A pocket is as high as its envelopes reach.
              for (final pocket in [
                find.byType(KnitPocket).first,
                find.byType(KnitPocket).last,
              ]) {
                expect(words.bottom, lessThan(tester.getRect(pocket).top));
              }
              expect(
                words.top,
                greaterThan(tester.getRect(find.byType(TabBarView)).bottom),
              );
            },
          );
        }
      }
    }

    testWidgets('is one button to screen readers, without its words', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, const HomeShell(), theme: appTheme);
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('New message'), findsOneWidget);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('New message'))
            .getSemanticsData()
            .actions,
        SemanticsAction.tap.index,
      );
      expect(find.bySemanticsLabel(RegExp('Dear future me')), findsNothing);
      semantics.dispose();
    });
  });

  for (final tab in HomeTab.values) {
    testWidgets('the last row of ${tab.name} scrolls clear of the fade', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final messages = FakeMessagesRepository();
      for (var i = 0; i < 9; i++) {
        messages.available.add(released('new$i'));
        messages.upcoming.add(sealed('sealed$i'));
      }
      await pump(
        tester,
        HomeShell(initialTab: tab),
        theme: appTheme,
        messages: messages,
      );
      await tester.pumpAndSettle();
      await tester.fling(find.byType(TabBarView), const Offset(0, -3000), 5000);
      await tester.pumpAndSettle();

      final lists = tester.getRect(find.byType(FadeOutBottom));
      expect(
        tester
            .getRect(
              find
                  .byType(tab == HomeTab.inbox ? EnvelopeTile : HungLetter)
                  .last,
            )
            .bottom,
        lessThanOrEqualTo(lists.bottom - FadeOutBottom.height),
      );
    });
  }

  group('the New message arrow', () {
    final arrow = find.byType(HintArrow);

    testWidgets('shows on both tabs of a fresh install', (tester) async {
      await pump(tester, const HomeShell(), tutorial: FakeTutorialRepository());
      await tester.pumpAndSettle();
      expect(arrow, findsOneWidget);
      expect(find.text('Start here'), findsOneWidget);

      await tester.tap(find.text('Sealed'));
      await tester.pumpAndSettle();
      expect(arrow, findsOneWidget);
      expect(find.text('Start here'), findsOneWidget);
    });

    testWidgets('says where to start in Italian', (tester) async {
      await pump(
        tester,
        const HomeShell(),
        tutorial: FakeTutorialRepository(),
        locale: const Locale('it'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Inizia qui'), findsOneWidget);
    });

    testWidgets('does not show with a stored letter', (tester) async {
      final messages = FakeMessagesRepository()
        ..upcoming.add(
          ScheduledMessage(
            id: 'restored',
            scheduledFor: DateTime(2030),
            timezone: 'Europe/Rome',
            createdAt: DateTime(2029),
          ),
        );
      await pump(
        tester,
        const HomeShell(),
        messages: messages,
        tutorial: FakeTutorialRepository(),
      );
      await tester.pumpAndSettle();

      expect(arrow, findsNothing);
      expect(find.text('Start here'), findsNothing);
    });

    testWidgets('does not show once dismissed', (tester) async {
      await pump(tester, const HomeShell());
      await tester.pumpAndSettle();

      expect(arrow, findsNothing);
    });

    testWidgets('nudges toward the page, and rests', (tester) async {
      await pump(tester, const HomeShell(), tutorial: FakeTutorialRepository());
      await tester.pump();
      await tester.pump();

      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(arrow, findsOneWidget);
    });

    testWidgets('is still with OS animations off', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pump(tester, const HomeShell(), tutorial: FakeTutorialRepository());
      await tester.pump();
      await tester.pump();

      expect(arrow, findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('adds nothing for screen readers', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, const HomeShell(), tutorial: FakeTutorialRepository());
      await tester.pumpAndSettle();

      expect(find.text('Start here'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Start here')), findsNothing);
      semantics.dispose();
    });

    for (final size in const [Size(320, 568), Size(360, 400)]) {
      testWidgets('leaves the lists and the page free on $size at large '
          'text', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pump(
          tester,
          const HomeShell(),
          tutorial: FakeTutorialRepository(),
        );
        await tester.pumpAndSettle();

        for (final tab in ['Inbox', 'Sealed']) {
          await tester.tap(find.text(tab));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final lists = tester.getRect(find.byType(TabBarView));
          // Rounding leaves a hair of overlap at most.
          expect(lists.bottom, lessThan(tester.getRect(arrow).top + 0.01));
          final words = tester.getRect(find.text('Start here'));
          expect(lists.bottom, lessThan(words.top + 0.01));
          expect(words.left, greaterThanOrEqualTo(0));
          expect(words.right, lessThan(tester.getRect(arrow).left + 0.01));
          final button = find.byType(NewLetterPage);
          expect(
            tester.getRect(arrow).bottom,
            lessThan(tester.getRect(button).top + 0.01),
          );
          expect(button.hitTestable(), findsOneWidget);
          // The words stay above the pockets' cuffs.
          expect(
            words.bottom,
            lessThan(tester.getRect(find.text(tab)).top),
          );
        }
      });
    }
  });
}
