import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/ui/button_seal.dart';
import 'package:laternote/core/ui/hint_arrow.dart';
import 'package:laternote/core/ui/knit_pocket.dart';
import 'package:laternote/features/home/presentation/home_shell.dart';
import 'package:laternote/features/messages/data/capsule.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/data/inbox_grouping_repository.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/data/scheduled_message.dart';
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
  }) => tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        messagesRepositoryProvider.overrideWithValue(
          messages ?? FakeMessagesRepository(),
        ),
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
      for (final size in const [Size(320, 568), Size(568, 320)]) {
        testWidgets('work with a screen reader and fit large text, $locale, '
            '$size', (tester) async {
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
            theme: appTheme,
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
          expect(find.text(l10n.sealedNext), findsOneWidget);

          final button = find.semantics.byPredicate(
            (node) => node.tooltip == l10n.homeNewMessage,
          );
          expect(button, isSemantics(isButton: true, hasTapAction: true));
          tester.semantics.tap(button);
          await tester.pumpAndSettle();
          expect(find.text('Compose'), findsOneWidget);
          semantics.dispose();
        });
      }
    }
  });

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

    testWidgets('nudges toward the button, and rests', (tester) async {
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

    for (final size in const [Size(320, 568), Size(568, 320)]) {
      testWidgets('leaves the lists and the button free on $size at large '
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
          final button = find.byType(SewnAddButton);
          expect(
            tester.getRect(arrow).bottom,
            lessThan(tester.getRect(button).top),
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
