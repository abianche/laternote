import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:laternote/app/routes.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/features/messages/application/compose_controllers.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/data/draft_repository.dart';
import 'package:laternote/features/messages/data/letter_image_repository.dart';
import 'package:laternote/features/messages/data/letter_voice_repository.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/presentation/compose_bar.dart';
import 'package:laternote/features/messages/presentation/compose_screen.dart';
import 'package:laternote/core/limits.dart';
import 'package:laternote/core/ui/letter_paper.dart';
import 'package:laternote/core/ui/stitches.dart';
import 'package:laternote/core/ui/yarn_ball.dart';
import 'package:laternote/features/messages/presentation/letter_image.dart';
import 'package:laternote/features/messages/presentation/letter_place.dart';
import 'package:laternote/features/messages/presentation/opening_fields.dart';
import 'package:laternote/features/messages/presentation/review_screen.dart';
import 'package:laternote/features/messages/presentation/seal_panel.dart';
import 'package:laternote/features/messages/presentation/upcoming_messages_list.dart';
import 'package:laternote/features/messages/presentation/voice_message.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:laternote/l10n/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';

import '../../notifications/fake_local_notifications_repository.dart';
import '../../../core/ui/sew.dart';
import '../fake_draft_repository.dart';
import '../fake_letter_image_repository.dart';
import '../fake_letter_voice_repository.dart';
import '../fake_messages_repository.dart';

void main() {
  final now = DateTime(2030, 1, 1, 12);
  final deliverAt = DateTime(2030, 6, 1, 9);
  late FakeMessagesRepository repository;
  late FakeDraftRepository drafts;
  late FakeLetterImageRepository images;
  late FakeLetterVoiceRepository voice;
  late FakeLocalNotificationsRepository notifications;
  late ProviderContainer container;

  Future<void> pumpApp(
    WidgetTester tester, {
    bool animations = true,
    Locale? locale,
    double textScale = 1,
    ThemeData? theme,
  }) async {
    final router = GoRouter(
      initialLocation: Routes.compose,
      routes: [
        GoRoute(
          path: Routes.home,
          builder: (_, _) => const Scaffold(body: UpcomingMessagesList()),
          routes: [
            GoRoute(
              path: 'compose',
              builder: (_, _) => const ComposeScreen(),
              routes: [
                GoRoute(
                  path: 'review',
                  builder: (_, _) => const ReviewScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localNotificationsRepositoryProvider.overrideWithValue(notifications),
          messagesRepositoryProvider.overrideWithValue(repository),
          draftRepositoryProvider.overrideWithValue(drafts),
          letterImageRepositoryProvider.overrideWithValue(images),
          letterVoiceRepositoryProvider.overrideWithValue(voice),
          clockProvider.overrideWithValue(() => now),
          deviceTimezoneProvider.overrideWithValue(
            const AsyncData('Europe/Rome'),
          ),
        ],
        child: MaterialApp.router(
          theme: theme ?? appTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: locale,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: !animations,
              textScaler: TextScaler.linear(textScale),
            ),
            child: child!,
          ),
        ),
      ),
    );
    container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    // The backup folder was already offered for the last time.
    FlutterSecureStorage.setMockInitialValues({'backup_offer_seals': '5'});
    repository = FakeMessagesRepository();
    drafts = FakeDraftRepository();
    images = FakeLetterImageRepository();
    voice = FakeLetterVoiceRepository();
    notifications = FakeLocalNotificationsRepository();
  });

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Future<void> tapTooltip(WidgetTester tester, String tooltip) async {
    await tester.ensureVisible(find.byTooltip(tooltip));
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
  }

  testWidgets('empty content blocks review', (tester) async {
    await pumpApp(tester);

    await tapButton(tester, 'Seal…');

    expect(find.text('Write something to your future self.'), findsOneWidget);
    expect(find.byType(ReviewScreen), findsNothing);
  });

  testWidgets('compose leaves when it opens to review', (tester) async {
    await pumpApp(tester);

    expect(find.text('On a date'), findsNothing);
    expect(find.text('When I choose'), findsNothing);
    expect(find.text('Pick a date and time'), findsNothing);
    expect(find.text('Open when…'), findsNothing);

    // Text alone is enough to go on.
    await tester.enterText(find.byType(TextFormField).first, 'Dear me');
    await tapButton(tester, 'Seal…');

    expect(find.byType(ReviewScreen), findsOneWidget);
    expect(find.text('On a date'), findsOneWidget);
    expect(find.text('Pick a date and time'), findsOneWidget);
  });

  group('bar', () {
    const adds = ['Record a voice message', 'Add an image', 'Add a place'];
    const shows = [
      'Show the voice message',
      'Show the image',
      'Show the place',
    ];
    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
    );

    void fillDraft({String body = 'Hi', String place = 'Turin'}) => drafts
      ..stored = (
        body: body,
        deliverAt: null,
        opensWhenChosen: false,
        openWhen: '',
        place: place,
      )
      ..image = png
      ..audio = Uint8List.fromList([1]);

    void useScreen(WidgetTester tester, Size size, {double keyboard = 0}) {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size
        ..viewInsets = FakeViewPadding(bottom: keyboard);
      addTearDown(tester.view.reset);
    }

    testWidgets('an empty draft shows no cards, only what can be added', (
      tester,
    ) async {
      await pumpApp(tester);

      for (final tooltip in adds) {
        expect(find.byTooltip(tooltip), findsOneWidget);
      }
      for (final text in ['Voice', 'Photo', 'Place']) {
        expect(find.text(text), findsOneWidget);
      }
      expect(find.byIcon(Icons.check), findsNothing);
      expect(find.byType(LetterImage), findsNothing);
      expect(find.byTooltip('Play voice message'), findsNothing);
      expect(find.text('Where are you writing from?'), findsNothing);
    });

    testWidgets('a restored draft shows its cards and marks its items', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      fillDraft();
      await pumpApp(tester);

      expect(find.byType(LetterImage), findsOneWidget);
      expect(find.byTooltip('Play voice message'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Turin'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsNWidgets(3));
      for (final (i, name) in ['Voice', 'Photo', 'Place'].indexed) {
        expect(find.byTooltip(adds[i]), findsNothing);
        expect(
          tester.getSemantics(find.text(name)),
          isSemantics(
            label: name,
            value: 'in the letter',
            tooltip: shows[i],
            isButton: true,
            hasTapAction: true,
          ),
        );
      }
      semantics.dispose();
    });

    testWidgets('an added item shows its card instead of adding another', (
      tester,
    ) async {
      useScreen(tester, const Size(320, 480));
      fillDraft(body: 'Line\n' * 60);
      await pumpApp(tester);

      for (final (i, card) in [
        find.byTooltip('Play voice message'),
        find.byType(LetterImage),
        find.text('Turin'),
      ].indexed) {
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        position.jumpTo(0);
        await tester.pumpAndSettle();
        expect(card.hitTestable(), findsNothing);

        await tester.tap(find.byTooltip(shows[i]));
        await tester.pumpAndSettle();

        expect(card.hitTestable(), findsOneWidget);
      }
      expect(images.picks, 0);
      expect(voice.recording, isFalse);
    });

    testWidgets('a new recording and place are scrolled into sight', (
      tester,
    ) async {
      useScreen(tester, const Size(320, 480));
      drafts.stored = (
        body: 'Line\n' * 60,
        deliverAt: null,
        opensWhenChosen: false,
        openWhen: '',
        place: null,
      );
      await pumpApp(tester);

      await tester.tap(find.byTooltip(adds[0]));
      await tester.pumpAndSettle();
      expect(find.text('Cut').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Cut'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(adds[2]));
      await tester.pumpAndSettle();
      final page = tester.getRect(find.byType(Woven));
      final place = tester.getRect(find.byType(TextFormField).last);
      expect(place.top, greaterThan(page.top));
      expect(place.bottom, lessThan(page.bottom));
    });

    testWidgets('a new photo is scrolled into sight', (tester) async {
      useScreen(tester, const Size(320, 480));
      drafts.stored = (
        body: 'Line\n' * 60,
        deliverAt: null,
        opensWhenChosen: false,
        openWhen: '',
        place: null,
      );
      images.picked = png;
      await pumpApp(tester);

      // Decoding the photo takes real time.
      await tester.runAsync(
        () => precacheImage(
          MemoryImage(png),
          tester.element(find.byType(ComposeScreen)),
        ),
      );
      await tapTooltip(tester, adds[1]);

      final photo = tester.getRect(find.byType(LetterImage));
      // A square photo as wide as the page, so its height was known.
      expect(photo.height, greaterThan(280));
      expect(photo.top, greaterThanOrEqualTo(kToolbarHeight));
      expect(photo.top, lessThan(kToolbarHeight + 40));
    });

    for (final keyboard in [0.0, 260.0]) {
      testWidgets('"Seal…" is in reach with a full letter and a keyboard of '
          '$keyboard', (tester) async {
        useScreen(tester, const Size(360, 640), keyboard: keyboard);
        fillDraft(body: 'Line\n' * 60);
        await pumpApp(tester);

        final seal = find.text('Seal…');
        expect(seal.hitTestable(), findsOneWidget);
        expect(tester.getRect(seal).bottom, lessThan(640 - keyboard));
        await tester.tap(seal);
        await tester.pumpAndSettle();
        expect(find.byType(ReviewScreen), findsOneWidget);
      });
    }

    testWidgets('a keyboard on a short screen leaves room to write', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      useScreen(tester, const Size(320, 568), keyboard: 253);
      await pumpApp(tester, textScale: 2);

      final bar = tester.getRect(
        find.descendant(
          of: find.byType(ComposeBar),
          matching: find.byType(SafeArea),
        ),
      );
      expect(bar.bottom, 568 - 253);
      expect(bar.top - kToolbarHeight, greaterThan(120));
      // Named by screen readers only.
      expect(find.text('Photo'), findsNothing);
      expect(
        tester.getSemantics(find.byTooltip('Add an image')),
        isSemantics(label: 'Photo', isButton: true),
      );
      semantics.dispose();
    });

    for (final locale in AppLocalizations.supportedLocales) {
      for (final scale in [1.0, 2.0, 3.0]) {
        testWidgets('fits a narrow screen at ${scale}x text in $locale', (
          tester,
        ) async {
          useScreen(tester, const Size(320, 640));
          fillDraft();
          await pumpApp(tester, locale: locale, textScale: scale);

          expect(tester.takeException(), isNull);
          final l10n = lookupAppLocalizations(locale);
          for (final target in [
            find.byTooltip(l10n.composeShowVoice),
            find.byTooltip(l10n.composeShowImage),
            find.byTooltip(l10n.composeShowPlace),
            find.ancestor(
              of: find.text(l10n.composeSeal),
              matching: find.bySubtype<FilledButton>(),
            ),
          ]) {
            final rect = tester.getRect(target);
            expect(rect.left, greaterThanOrEqualTo(0));
            expect(rect.right, lessThanOrEqualTo(320));
            expect(rect.bottom, lessThanOrEqualTo(640));
            expect(rect.shortestSide, greaterThanOrEqualTo(48));
          }
        });
      }
    }
  });

  group('image', () {
    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
    );
    final preview = find.byWidgetPredicate(
      (w) => w is Image && w.semanticLabel == 'Image attached to the letter',
    );

    testWidgets('a picked image is previewed and can be removed', (
      tester,
    ) async {
      await pumpApp(tester);
      images.picked = png;

      await tapTooltip(tester, 'Add an image');

      expect(preview, findsOneWidget);
      expect(find.byTooltip('Add an image'), findsNothing);
      expect(drafts.image, png);

      await tapButton(tester, 'Remove image');

      expect(preview, findsNothing);
      expect(find.byTooltip('Add an image'), findsOneWidget);
      expect(drafts.image, isNull);
    });

    testWidgets('an image that cannot be used says so', (tester) async {
      await pumpApp(tester);
      images.error = const ImageError();

      await tapTooltip(tester, 'Add an image');

      expect(
        find.text("Couldn't use this image. Try another one."),
        findsOneWidget,
      );
      expect(find.byType(LetterImage), findsNothing);
    });

    testWidgets('shows progress and blocks sealing and discarding while '
        'adding', (tester) async {
      await pumpApp(tester);
      images
        ..picked = png
        ..gate = Completer<void>();
      IconButton discard() => tester.widget(
        find.widgetWithIcon(IconButton, Icons.delete_outline),
      );
      FilledButton seal() => tester.widget(
        find.ancestor(
          of: find.text('Seal…'),
          matching: find.byWidgetPredicate((w) => w is FilledButton),
        ),
      );

      await tester.ensureVisible(find.byTooltip('Add an image'));
      await tester.tap(find.byTooltip('Add an image'));
      await tester.pump();

      expect(find.text('Adding the image…'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(discard().onPressed, isNull);
      expect(seal().onPressed, isNull);

      await tester.tap(find.byTooltip('Add an image'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(images.picks, 1);

      images.gate!.complete();
      await tester.pumpAndSettle();

      expect(preview, findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(discard().onPressed, isNotNull);
      expect(seal().onPressed, isNotNull);
    });

    testWidgets('a failed pick can be retried', (tester) async {
      await pumpApp(tester);
      images.error = const UnexpectedError();

      await tapTooltip(tester, 'Add an image');
      expect(find.byTooltip('Add an image'), findsOneWidget);

      images
        ..error = null
        ..picked = png;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(images.picks, 2);
      expect(preview, findsOneWidget);
      expect(drafts.image, png);
    });

    testWidgets('a cancelled pick shows nothing', (tester) async {
      await pumpApp(tester);

      await tapTooltip(tester, 'Add an image');

      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(LetterImage), findsNothing);
    });

    testWidgets('a saved image is restored, reviewed and sealed', (
      tester,
    ) async {
      drafts
        ..stored = (
          body: 'Look',
          deliverAt: deliverAt,
          opensWhenChosen: false,
          openWhen: '',
          place: null,
        )
        ..image = png;
      await pumpApp(tester);
      expect(preview, findsOneWidget);

      await tapButton(tester, 'Seal…');
      expect(find.byType(ReviewScreen), findsOneWidget);
      expect(preview, findsOneWidget);
      expect(find.text('Remove image'), findsNothing);

      await sew(tester);

      expect(repository.images.single, png);
      expect(drafts.image, isNull);
    });
  });

  group('voice message', () {
    final play = find.byTooltip('Play voice message');
    final stop = find.text('Cut');
    double ball(WidgetTester tester) =>
        tester.widget<RecordingYarn>(find.byType(RecordingYarn)).left;

    Future<void> record(WidgetTester tester) async {
      await tapTooltip(tester, 'Record a voice message');
    }

    testWidgets('is recorded, played back and removed', (tester) async {
      await pumpApp(tester);
      expect(voice.prompts, 0);

      await record(tester);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('0:03'), findsOneWidget);
      expect(find.text('1:57 of yarn left'), findsOneWidget);

      await tester.tap(stop);
      await tester.pumpAndSettle();
      expect(drafts.audio, voice.recorded);

      await tester.tap(play);
      await tester.pumpAndSettle();
      expect(voice.playback!.playing, isTrue);
      expect(voice.playback!.audio, voice.recorded);

      await tapButton(tester, 'Remove recording');
      expect(drafts.audio, isNull);
      expect(voice.playback!.closed, isTrue);
      expect(find.byTooltip('Record a voice message'), findsOneWidget);
    });

    testWidgets('the ball unwinds in 2 minutes, then it stops and is kept', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.ensureVisible(find.text('Voice'));
      await tester.tap(find.text('Voice'));
      await tester.pump();
      await tester.pump();
      expect(ball(tester), 1);
      expect(find.text('2:00 of yarn left'), findsOneWidget);

      await tester.pump(const Duration(minutes: 1));
      expect(ball(tester), 0.5);
      expect(find.text('1:00'), findsOneWidget);
      expect(find.text('1:00 of yarn left'), findsOneWidget);

      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(find.byType(RecordingYarn), findsNothing);
      expect(voice.recording, isFalse);
      expect(drafts.audio, voice.recorded);
      expect(play, findsOneWidget);
    });

    for (final animations in [true, false]) {
      testWidgets(
        'the thread ${animations ? 'follows' : 'does not follow'} the '
        'microphone with animations ${animations ? 'on' : 'off'}',
        (tester) async {
          final levels = StreamController<double>.broadcast();
          addTearDown(levels.close);
          voice.levels = levels.stream;
          await pumpApp(tester, animations: animations);
          await record(tester);

          expect(levels.hasListener, animations);
          levels
            ..add(0.2)
            ..add(0.8);
          await tester.pumpAndSettle();
          expect(
            tester.widget<RecordingYarn>(find.byType(RecordingYarn)).levels,
            animations ? [0.8, 0.2] : null,
          );

          await tester.tap(stop);
          await tester.pumpAndSettle();
          expect(levels.hasListener, isFalse);
        },
      );
    }

    for (final (locale, tile, used, cut) in [
      (
        const Locale('en'),
        'Voice',
        '0:00 recorded',
        'Cut: stop and keep the recording',
      ),
      (
        const Locale('it'),
        'Voce',
        '0:00 registrati',
        'Taglia: ferma e conserva la registrazione',
      ),
    ]) {
      testWidgets('works with a screen reader and large text in $locale', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        tester.view
          ..physicalSize = const Size(320, 640)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pumpApp(tester, locale: locale, textScale: 2);
        Future<void> act(FinderBase<SemanticsNode> node) async {
          tester.semantics.tap(node);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        await tester.ensureVisible(find.text(tile));
        await tester.pumpAndSettle();
        await act(find.semantics.byLabel(tile));
        expect(voice.recording, isTrue);
        expect(find.bySemanticsLabel(RegExp(used)), findsOneWidget);

        final button = find.widgetWithText(
          FilledButton,
          locale.languageCode == 'it' ? 'Taglia' : 'Cut',
        );
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
        await act(find.semantics.byLabel(cut));
        expect(drafts.audio, voice.recorded);

        await tester.ensureVisible(find.byType(VoiceButton));
        await tester.tap(find.byType(VoiceButton));
        await tester.pumpAndSettle();
        expect(voice.playback!.playing, isTrue);
        expect(find.text('0:00 / 1:05'), findsOneWidget);
        expect(tester.takeException(), isNull);
        semantics.dispose();
      });
    }

    testWidgets('recording again keeps the old one until it ends', (
      tester,
    ) async {
      final old = drafts.audio = Uint8List.fromList([9]);
      await pumpApp(tester);

      await tapButton(tester, 'Record again');
      expect(stop, findsOneWidget);
      expect(drafts.audio, old);

      await tester.tap(stop);
      await tester.pumpAndSettle();
      expect(drafts.audio, voice.recorded);
    });

    testWidgets('explains the microphone before the system prompt', (
      tester,
    ) async {
      voice.allowed = false;
      await pumpApp(tester);

      await record(tester);
      expect(find.text('Record your voice'), findsOneWidget);
      expect(voice.prompts, 0);

      voice.grants = true;
      await tapButton(tester, 'Continue');
      expect(voice.prompts, 1);
      expect(stop, findsOneWidget);
      await tester.tap(stop);
      await tester.pumpAndSettle();
    });

    testWidgets('a denied microphone says how to turn it on', (tester) async {
      voice.allowed = false;
      await pumpApp(tester);

      await record(tester);
      await tapButton(tester, 'Continue');
      expect(find.text('The microphone is off'), findsOneWidget);
      expect(find.textContaining("your device's settings"), findsOneWidget);

      await tapButton(tester, 'Open settings');
      expect(voice.settingsOpened, 1);
      expect(voice.recording, isFalse);
      expect(find.byTooltip('Record a voice message'), findsOneWidget);
    });

    testWidgets('a failed recording says so', (tester) async {
      voice.recordError = const RecordingError();
      await pumpApp(tester);

      await record(tester);

      expect(
        find.text("Couldn't record the voice message. Please try again."),
        findsOneWidget,
      );
    });

    testWidgets('sealing waits for the recording to end', (tester) async {
      drafts.stored = (
        body: 'Hi',
        deliverAt: deliverAt,
        opensWhenChosen: false,
        openWhen: '',
        place: null,
      );
      await pumpApp(tester);
      await record(tester);

      await tapButton(tester, 'Seal…');
      expect(find.byType(ReviewScreen), findsNothing);

      await tester.ensureVisible(stop);
      await tester.tap(stop);
      await tester.pumpAndSettle();
      await tapButton(tester, 'Seal…');
      expect(find.byType(ReviewScreen), findsOneWidget);
      expect(play, findsOneWidget);
      expect(find.text('Remove recording'), findsNothing);

      await sew(tester);
      expect(repository.audios.single, voice.recorded);
      expect(drafts.audio, isNull);
    });

    testWidgets('going to the background keeps what was recorded', (
      tester,
    ) async {
      await pumpApp(tester);
      await record(tester);

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(drafts.audio, voice.recorded);
      expect(play, findsOneWidget);
    });

    testWidgets('leaving keeps what was recorded', (tester) async {
      await pumpApp(tester);
      await record(tester);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(ComposeScreen), findsNothing);
      expect(voice.recording, isFalse);
      expect(drafts.audio, voice.recorded);
    });

    testWidgets('discarding the draft drops what is being recorded', (
      tester,
    ) async {
      await pumpApp(tester);
      await record(tester);

      await tester.tap(find.byTooltip('Discard draft'));
      await tester.pumpAndSettle();
      await tapButton(tester, 'Discard');

      expect(voice.recording, isFalse);
      expect(voice.cancels, 1);
      expect(drafts.audio, isNull);
    });
  });

  group('place', () {
    // The body comes first, the place last.
    final placeField = find.byType(TextFormField).last;

    testWidgets('is autosaved, reviewed, sealed and not listed', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Dear future me,'),
        'Dear me',
      );
      await tapTooltip(tester, 'Add a place');
      await tester.enterText(placeField, ' On the balcony, Turin ');
      await tester.pump(draftSaveDelay * 2);
      expect(drafts.stored?.place, 'On the balcony, Turin');

      container.read(composeDraftProvider.notifier).setDeliverAt(deliverAt);
      await tapButton(tester, 'Seal…');
      expect(find.byType(ReviewScreen), findsOneWidget);
      expect(find.text('On the balcony, Turin'), findsOneWidget);

      await sew(tester);

      expect(repository.places.single, 'On the balcony, Turin');
      expect(find.byType(UpcomingMessagesList), findsOneWidget);
      expect(find.textContaining('Turin'), findsNothing);
      expect(drafts.stored, isNull);
    });

    bool placeFocused(WidgetTester tester) => tester
        .widget<EditableText>(
          find.descendant(of: placeField, matching: find.byType(EditableText)),
        )
        .focusNode
        .hasFocus;

    testWidgets('add place opens the field focused; left blank it goes '
        'away', (tester) async {
      await pumpApp(tester);
      expect(find.text('Where are you writing from?'), findsNothing);

      await tapTooltip(tester, 'Add a place');
      expect(find.text('Where are you writing from?'), findsOneWidget);
      expect(find.byTooltip('Add a place'), findsNothing);
      expect(placeFocused(tester), isTrue);

      await tester.enterText(placeField, '  ');
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();

      expect(find.text('Where are you writing from?'), findsNothing);
      expect(find.byTooltip('Add a place'), findsOneWidget);
      await tester.pump(draftSaveDelay);
      expect(drafts.stored?.place, isNull);
    });

    testWidgets('add place takes the focus from the letter', (tester) async {
      await pumpApp(tester);
      await tester.showKeyboard(find.byType(TextFormField).first);

      await tapTooltip(tester, 'Add a place');
      expect(placeFocused(tester), isTrue);
      tester.testTextInput.enterText('Turin');
      await tester.pump(draftSaveDelay);

      expect(drafts.stored?.place, 'Turin');
      expect(drafts.stored?.body, isEmpty);
    });

    testWidgets('a tap on the card edits the place', (tester) async {
      await pumpApp(tester);
      await tapTooltip(tester, 'Add a place');
      await tester.enterText(placeField, 'Turin');
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      expect(placeFocused(tester), isFalse);

      await tester.tap(
        find.descendant(
          of: find.byType(Card),
          matching: find.byIcon(Icons.place_outlined),
        ),
      );
      await tester.pump(draftSaveDelay);

      expect(placeFocused(tester), isTrue);
      // Typed straight onto the card: no field fill, no ink on the card.
      expect(
        tester
            .widget<TextField>(
              find.descendant(of: placeField, matching: find.byType(TextField)),
            )
            .decoration!
            .filled,
        isFalse,
      );
      expect(
        find.descendant(
          of: find.ancestor(of: placeField, matching: find.byType(Card)).first,
          matching: find.byType(InkWell),
        ),
        findsNothing,
      );
    });

    testWidgets('a saved place is restored', (tester) async {
      drafts.stored = (
        body: 'Hi',
        deliverAt: null,
        opensWhenChosen: false,
        openWhen: '',
        place: 'Turin',
      );
      await pumpApp(tester);

      expect(
        tester.widget<TextFormField>(placeField).controller!.text,
        'Turin',
      );
    });

    testWidgets('a restored place stays open while it is cleared', (
      tester,
    ) async {
      drafts.stored = (
        body: 'Hi',
        deliverAt: null,
        opensWhenChosen: false,
        openWhen: '',
        place: 'Turin',
      );
      await pumpApp(tester);

      await tester.enterText(placeField, '');
      await tester.pump(draftSaveDelay);
      expect(placeFocused(tester), isTrue);
      expect(find.byTooltip('Add a place'), findsNothing);

      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Add a place'), findsOneWidget);
    });

    testWidgets('a blank place is sealed as none and not reviewed', (
      tester,
    ) async {
      drafts.stored = (
        body: 'Hi',
        deliverAt: deliverAt,
        opensWhenChosen: false,
        openWhen: '',
        place: null,
      );
      await pumpApp(tester);
      await tapTooltip(tester, 'Add a place');
      await tester.enterText(placeField, '   ');
      await tapButton(tester, 'Seal…');

      expect(find.byType(LetterPlace), findsNothing);
      await sew(tester);
      expect(repository.places.single, isNull);
    });

    testWidgets('a place over the limit blocks sealing', (tester) async {
      drafts.stored = (
        body: 'Hi',
        deliverAt: deliverAt,
        opensWhenChosen: false,
        openWhen: '',
        place: null,
      );
      await pumpApp(tester);
      await tapTooltip(tester, 'Add a place');
      // Flags are one character each but two code points, which is what
      // the database counts.
      await tester.enterText(placeField, '🇮🇹' * maxPlaceLength);
      await tapButton(tester, 'Seal…');

      expect(
        find.text('Keep the place under $maxPlaceLength characters.'),
        findsOneWidget,
      );
      expect(find.byType(ReviewScreen), findsNothing);
    });
  });

  testWidgets('a field with an error is scrolled into sight', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 480);
    addTearDown(tester.view.reset);
    drafts.stored = (
      body: 'Line\n' * 60,
      deliverAt: null,
      opensWhenChosen: false,
      openWhen: '',
      place: '🇮🇹' * maxPlaceLength,
    );
    await pumpApp(tester);
    final placeError = find.text(
      'Keep the place under $maxPlaceLength characters.',
    );

    await tester.tap(find.text('Seal…'));
    await tester.pumpAndSettle();
    expect(placeError.hitTestable(), findsOneWidget);

    // The letter comes first when both are wrong.
    await tester.enterText(find.byType(TextFormField).first, '');
    await tester.ensureVisible(find.byType(TextFormField).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seal…'));
    await tester.pumpAndSettle();
    expect(
      find.text('Write something to your future self.').hitTestable(),
      findsOneWidget,
    );
    expect(find.byType(ReviewScreen), findsNothing);
  });

  Future<void> toReview(WidgetTester tester) async {
    await tester.enterText(find.byType(TextFormField).first, 'Dear me');
    await tapButton(tester, 'Seal…');
  }

  group('opening on a date', () {
    testWidgets('sealing without a date shows the error and seals nothing', (
      tester,
    ) async {
      await pumpApp(tester);
      await toReview(tester);
      expect(find.text('Pick a delivery date and time.'), findsNothing);

      await sew(tester);

      expect(find.text('Pick a delivery date and time.'), findsOneWidget);
      expect(find.byType(ReviewScreen), findsOneWidget);
      expect(repository.calls, isEmpty);
    });

    testWidgets('a past date shows the error and seals nothing', (
      tester,
    ) async {
      await pumpApp(tester);
      await toReview(tester);
      container
          .read(composeDraftProvider.notifier)
          .setDeliverAt(now.subtract(const Duration(hours: 1)));
      await sew(tester);

      expect(find.text('Pick a time in the future.'), findsOneWidget);
      expect(repository.calls, isEmpty);
    });

    testWidgets('picking it leaves the keyboard closed', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byType(TextFormField).first);
      await tester.pump();
      await toReview(tester);

      await tapButton(tester, 'Pick a date and time');
      await tapButton(tester, 'Pick the date');
      await tapButton(tester, 'Cancel');
      await tapButton(tester, '1 year');
      await tapButton(tester, 'Done');

      expect(
        container.read(composeDraftProvider).requireValue.deliverAt,
        DateTime(2031, 1, 1, 9),
      );
      expect(
        tester.widgetList<EditableText>(
          find.byType(EditableText, skipOffstage: false),
        ),
        everyElement(
          isA<EditableText>().having(
            (e) => e.focusNode.hasFocus,
            'focused',
            isFalse,
          ),
        ),
      );
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('a picked date survives Edit and is saved', (tester) async {
      await pumpApp(tester);
      await toReview(tester);
      container.read(composeDraftProvider.notifier).setDeliverAt(deliverAt);
      await tester.pump();
      expect(find.text('Saturday, June 1, 2030 at 9:00 AM'), findsOneWidget);
      expect(drafts.stored?.deliverAt, deliverAt);

      await tapButton(tester, 'Edit');
      expect(find.byType(ComposeScreen), findsOneWidget);
      await tapButton(tester, 'Seal…');

      expect(find.text('Saturday, June 1, 2030 at 9:00 AM'), findsOneWidget);
    });

    testWidgets('the date shows in Italian, with no time zone name', (
      tester,
    ) async {
      await pumpApp(tester, locale: const Locale('it'));
      await tester.enterText(find.byType(TextFormField).first, 'Caro me');
      await tapButton(tester, 'Sigilla…');
      container.read(composeDraftProvider.notifier).setDeliverAt(deliverAt);
      await tester.pump();

      expect(find.text('sabato 1 giugno 2030 alle 09:00'), findsOneWidget);
      expect(find.textContaining('Europe/Rome'), findsNothing);
    });

    testWidgets('a failed draft save is shown on review', (tester) async {
      await pumpApp(tester);
      await toReview(tester);
      expect(find.textContaining('Not saved on this device'), findsNothing);

      drafts.saveError = Exception('disk full');
      container.read(composeDraftProvider.notifier).setDeliverAt(deliverAt);
      await tester.pumpAndSettle();

      expect(find.textContaining('Not saved on this device'), findsOneWidget);
    });
  });

  testWidgets('review then seal saves and lists it at home', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Dear me');
    container.read(composeDraftProvider.notifier).setDeliverAt(deliverAt);
    await tapButton(tester, 'Seal…');

    expect(find.byType(ReviewScreen), findsOneWidget);
    expect(find.text('Dear me'), findsOneWidget);
    expect(find.text('Saturday, June 1, 2030 at 9:00 AM'), findsOneWidget);
    expect(find.textContaining('Europe/Rome'), findsNothing);

    await sew(tester);

    expect(repository.calls.single, (
      body: 'Dear me',
      scheduledFor: deliverAt,
      timezone: 'Europe/Rome',
    ));
    expect(find.byType(UpcomingMessagesList), findsOneWidget);
    expect(
      find.text('Sealed until Saturday, June 1, 2030 at 9:00 AM.'),
      findsOneWidget,
    );
    expect(find.textContaining('Europe/Rome'), findsNothing);
    expect(find.text('Jun 1, 2030'), findsOneWidget);
    expect(find.text('Dear me'), findsNothing);
    expect(drafts.stored, isNull);
  });

  testWidgets('offers a backup folder after the notifications question', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    notifications.status = NotificationAccess.notDetermined;
    await pumpApp(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Dear me');
    container.read(composeDraftProvider.notifier).setDeliverAt(deliverAt);
    await tapButton(tester, 'Seal…');
    await sew(tester);

    final backup = find.text('Keep a copy of your letters?');
    expect(find.text('Know when it opens'), findsOneWidget);
    expect(backup, findsNothing);
    await tapButton(tester, 'Not now');
    expect(backup, findsOneWidget);
    await tapButton(tester, 'Ask me later');

    expect(repository.calls, hasLength(1));
    expect(find.byType(UpcomingMessagesList), findsOneWidget);
    expect(find.textContaining('Sealed until'), findsOneWidget);
  });

  /// Opens review with a letter that opens on [deliverAt].
  Future<void> reviewLetter(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) async {
    drafts.stored = (
      body: 'Dear me',
      deliverAt: deliverAt,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    );
    await pumpApp(tester, locale: locale, textScale: textScale);
    await tapButton(tester, lookupAppLocalizations(locale).composeSeal);
    expect(find.byType(ReviewScreen), findsOneWidget);
  }

  testWidgets('letting go of the needle at 90% seals nothing', (tester) async {
    await reviewLetter(tester);
    await sew(tester, 0.9);

    expect(repository.calls, isEmpty);
    expect(drafts.stored?.body, 'Dear me');
    await tapButton(tester, 'Edit');
    expect(find.byType(ComposeScreen), findsOneWidget);
  });

  testWidgets('after a failed seal it can be sewn again', (tester) async {
    repository.error = const UnexpectedError();
    await reviewLetter(tester);
    await sew(tester);
    final reason = find.text(AppLocalizationsEn().errorUnexpected);
    expect(reason.hitTestable(), findsOneWidget);
    expect(find.text('Slide the needle to sew it shut'), findsOneWidget);

    repository.error = null;
    await sew(tester);
    expect(repository.upcoming, hasLength(1));
    expect(find.byType(UpcomingMessagesList), findsOneWidget);
  });

  group('the needle', () {
    final photo = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
    );

    /// Opens review with a long letter, a photo and a voice message.
    Future<void> reviewLong(
      WidgetTester tester, {
      DateTime? deliverAt,
      String? openWhen,
      Size size = const Size(320, 568),
      double textScale = 1,
      Locale locale = const Locale('en'),
      ThemeData? theme,
    }) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size;
      addTearDown(tester.view.reset);
      drafts
        ..stored = (
          body: 'Line\n' * 60,
          deliverAt: deliverAt,
          opensWhenChosen: openWhen != null,
          openWhen: openWhen ?? '',
          place: 'Turin',
        )
        ..image = photo
        ..audio = Uint8List.fromList([1]);
      await pumpApp(tester, textScale: textScale, locale: locale, theme: theme);
      await tester.tap(find.text(lookupAppLocalizations(locale).composeSeal));
      await tester.pumpAndSettle();
      expect(find.byType(ReviewScreen), findsOneWidget);
    }

    ScrollPosition page(WidgetTester tester) => tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(Form),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;

    testWidgets('is in reach of a long letter and seals it once', (
      tester,
    ) async {
      await reviewLong(tester, deliverAt: deliverAt);
      final tops = [
        find.byType(OpeningFields),
        find.byType(LetterPaper),
        find.byType(LetterPlace),
        find.byType(VoiceMessage),
        find.byType(LetterImage),
        find.text('Edit'),
      ].map((part) => tester.getTopLeft(part).dy).toList();
      expect(tops, [...tops]..sort());

      expect(sewingStrip.hitTestable(), findsOneWidget);
      final strip = tester.getRect(sewingStrip);
      page(tester).jumpTo(page(tester).maxScrollExtent);
      await tester.pumpAndSettle();
      expect(tester.getRect(sewingStrip), strip);
      expect(find.text('Edit').hitTestable(), findsOneWidget);

      await sew(tester);
      expect(repository.calls, hasLength(1));
    });

    for (final (name, openWhen, error) in [
      ('date', null, 'Pick a delivery date and time.'),
      ('note', '', AppLocalizationsEn().validationOpenWhenEmpty),
    ]) {
      testWidgets('scrolls to a missing $name', (tester) async {
        await reviewLong(tester, openWhen: openWhen);
        page(tester).jumpTo(page(tester).maxScrollExtent);
        await tester.pumpAndSettle();
        await sew(tester);

        expect(find.text(error).hitTestable(), findsOneWidget);
        expect(repository.calls, isEmpty);
      });
    }

    testWidgets('has the reason of a failed seal in its panel', (tester) async {
      repository.error = const UnexpectedError();
      await reviewLong(tester, deliverAt: deliverAt);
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

      repository.error = null;
      await sew(tester);
      expect(repository.upcoming, hasLength(1));
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('leaves room for the note over a keyboard at ${scale}x', (
        tester,
      ) async {
        await reviewLong(tester, openWhen: 'You miss me', textScale: scale);
        final hint = find.text(AppLocalizationsEn().reviewSealedWhenChosenHint);
        expect(hint, findsOneWidget);
        final note = find.widgetWithText(TextFormField, 'You miss me');
        await tester.ensureVisible(note);
        await tester.tap(note);
        tester.view.viewInsets = const FakeViewPadding(bottom: 253);
        await tester.pumpAndSettle();

        expect(hint, findsNothing);
        final strip = tester.getRect(sewingStrip);
        expect(strip.bottom, lessThanOrEqualTo(568 - 253));
        final caret = tester.getRect(
          find.descendant(of: note, matching: find.byType(EditableText)),
        );
        expect(caret.top, greaterThanOrEqualTo(kToolbarHeight));
        expect(
          caret.bottom,
          lessThanOrEqualTo(tester.getRect(find.byType(SealPanel)).top),
        );
        expect(tester.takeException(), isNull);

        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();
        expect(hint, findsOneWidget);
      });
    }

    for (final (size, statusBar, scale) in [
      (const Size(800, 360), 24.0, 1.0),
      (const Size(667, 375), 0.0, 2.0),
    ]) {
      testWidgets('gives its room to the note on a short screen, $size', (
        tester,
      ) async {
        tester.view.padding = FakeViewPadding(top: statusBar);
        await reviewLong(
          tester,
          openWhen: 'You miss me',
          size: size,
          textScale: scale,
        );
        final note = find.widgetWithText(TextFormField, 'You miss me');
        await tester.ensureVisible(note);
        await tester.pumpAndSettle();
        await tester.tap(note);
        tester.view.viewInsets = const FakeViewPadding(bottom: 200);
        await tester.pumpAndSettle();

        final line = tester.getRect(
          find.descendant(of: note, matching: find.byType(EditableText)),
        );
        expect(line.top, greaterThanOrEqualTo(statusBar + kToolbarHeight));
        expect(line.bottom, lessThanOrEqualTo(size.height - 200));
        expect(
          line.bottom,
          lessThanOrEqualTo(tester.getRect(find.byType(SealPanel)).top),
        );
        expect(tester.takeException(), isNull);

        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();
        expect(sewingStrip.hitTestable(), findsOneWidget);
      });
    }

    testWidgets('is clear of the gesture area at the bottom', (tester) async {
      tester.view
        ..systemGestureInsets = const FakeViewPadding(bottom: 48)
        ..padding = const FakeViewPadding(bottom: 24);
      await reviewLong(tester, deliverAt: deliverAt);
      final hint = find.text(AppLocalizationsEn().reviewSealedHint);
      expect(tester.getRect(hint).bottom, lessThanOrEqualTo(568 - 48));
      expect(
        tester.getRect(sewingStrip).bottom,
        lessThan(tester.getRect(hint).top),
      );
    });

    for (final locale in AppLocalizations.supportedLocales) {
      for (final (mode, theme) in [
        ('light', appTheme),
        ('dark', appDarkTheme),
      ]) {
        testWidgets('fits a small screen at 2x text size, $locale, $mode', (
          tester,
        ) async {
          await reviewLong(
            tester,
            deliverAt: deliverAt,
            textScale: 2,
            locale: locale,
            theme: theme,
          );
          expect(sewingStrip.hitTestable(), findsOneWidget);
          expect(
            tester.getSize(sewingStrip).height,
            greaterThanOrEqualTo(48),
          );
          expect(tester.takeException(), isNull);

          await sew(tester);
          expect(repository.calls, hasLength(1));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('a screen reader seals with a plain action, $locale', (
      tester,
    ) async {
      await reviewLetter(tester, locale: locale);
      await tester.ensureVisible(sewingStrip);
      await tester.pumpAndSettle();
      tester.semantics.performAction(
        find.semantics.byLabel(lookupAppLocalizations(locale).reviewSealButton),
        SemanticsAction.tap,
      );
      await tester.pumpAndSettle();

      expect(repository.calls, hasLength(1));
      expect(find.byType(UpcomingMessagesList), findsOneWidget);
    });
  }

  testWidgets('with animations off, sealing ends the same way', (
    tester,
  ) async {
    await pumpApp(tester, animations: false);
    await tester.enterText(find.byType(TextFormField).first, 'Dear me');
    container.read(composeDraftProvider.notifier).setDeliverAt(deliverAt);
    await tapButton(tester, 'Seal…');
    await sew(tester);

    expect(repository.calls, hasLength(1));
    expect(find.byType(UpcomingMessagesList), findsOneWidget);
    expect(find.textContaining('Sealed until'), findsOneWidget);
    expect(drafts.stored, isNull);
  });

  testWidgets('offers notifications after sealing while undecided', (
    tester,
  ) async {
    notifications.status = NotificationAccess.notDetermined;
    await pumpApp(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Dear me');
    container.read(composeDraftProvider.notifier).setDeliverAt(deliverAt);
    await tapButton(tester, 'Seal…');
    await sew(tester);

    expect(repository.calls, hasLength(1));
    expect(find.text('Know when it opens'), findsOneWidget);

    await tapButton(tester, 'Turn on');

    expect(notifications.calls, ['requestPermission']);
    expect(find.byType(UpcomingMessagesList), findsOneWidget);
  });

  group('opening when chosen', () {
    Future<void> chooseWhenChosen(WidgetTester tester) async {
      await toReview(tester);
      await tapButton(tester, 'When I choose');
    }

    Finder noteField() => find.widgetWithText(TextFormField, 'Open when…');

    testWidgets('needs a note instead of a date', (tester) async {
      await pumpApp(tester);
      await chooseWhenChosen(tester);

      expect(find.text('Deliver on'), findsNothing);
      await tester.enterText(noteField(), '   ');
      await sew(tester);

      expect(find.byType(ReviewScreen), findsOneWidget);
      expect(find.text('Write when to open it.'), findsOneWidget);
      expect(find.text('Pick a delivery date and time.'), findsNothing);
      expect(repository.calls, isEmpty);
    });

    testWidgets('is reviewed, sealed with its note and listed', (
      tester,
    ) async {
      notifications.status = NotificationAccess.notDetermined;
      await pumpApp(tester);
      await chooseWhenChosen(tester);
      await tester.enterText(noteField(), ' Open when you feel sad ');
      expect(find.textContaining('until you choose to open it'), findsOne);

      await sew(tester);

      expect(repository.calls.single, (
        body: 'Dear me',
        scheduledFor: null,
        timezone: 'Europe/Rome',
      ));
      expect(repository.openWhens.single, 'Open when you feel sad');
      // Nothing to be notified about.
      expect(find.text('Know when it opens'), findsNothing);
      expect(find.byType(UpcomingMessagesList), findsOneWidget);
      expect(find.text('Sealed. Open it when you choose.'), findsOneWidget);
      expect(find.text('Open when you feel sad'), findsOneWidget);
      expect(drafts.stored, isNull);
    });

    testWidgets('a picked date is kept and sealed when switching back', (
      tester,
    ) async {
      await pumpApp(tester);
      container.read(composeDraftProvider.notifier).setDeliverAt(deliverAt);
      await chooseWhenChosen(tester);
      await tester.enterText(noteField(), 'Open when it snows');
      await tapButton(tester, 'On a date');
      expect(find.text('Saturday, June 1, 2030 at 9:00 AM'), findsOneWidget);
      await tapButton(tester, 'When I choose');
      expect(find.text('Open when it snows'), findsOneWidget);
      await tapButton(tester, 'On a date');
      await sew(tester);

      expect(repository.calls.single.scheduledFor, deliverAt);
      expect(repository.openWhens.single, isNull);
    });

    testWidgets('the choice and note are saved and restored', (
      tester,
    ) async {
      await pumpApp(tester);
      await chooseWhenChosen(tester);
      await tester.enterText(noteField(), 'Open when you feel sad');
      await tester.pump(draftSaveDelay * 2);

      expect(drafts.stored?.opensWhenChosen, isTrue);
      expect(drafts.stored?.openWhen, 'Open when you feel sad');

      await tapButton(tester, 'Edit');
      await tapButton(tester, 'Seal…');
      expect(noteField(), findsOneWidget);
      expect(find.text('Open when you feel sad'), findsOneWidget);
    });

    testWidgets('backgrounding the app saves a pending note', (tester) async {
      await pumpApp(tester);
      await chooseWhenChosen(tester);
      await tester.enterText(noteField(), 'Open when it rains');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();

      expect(drafts.stored?.openWhen, 'Open when it rains');
    });

    testWidgets('a failed seal returns to review with the note', (
      tester,
    ) async {
      repository.error = const UnexpectedError();
      await pumpApp(tester);
      await chooseWhenChosen(tester);
      await tester.enterText(noteField(), 'Open when it rains');
      await sew(tester);

      expect(find.text(AppLocalizationsEn().errorUnexpected), findsOneWidget);
      expect(find.text('Open when it rains'), findsOneWidget);
    });
  });

  testWidgets('reopening compose restores the saved draft', (tester) async {
    drafts.stored = (
      body: 'Half written',
      deliverAt: deliverAt,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    );
    await pumpApp(tester);

    expect(find.text('Half written'), findsOneWidget);
    await tapButton(tester, 'Seal…');
    expect(find.text('Saturday, June 1, 2030 at 9:00 AM'), findsOneWidget);
  });

  testWidgets('edits are saved locally, not sealed', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Dear me');
    await tester.pump(draftSaveDelay);

    expect(drafts.stored?.body, 'Dear me');
    expect(repository.calls, isEmpty);
  });

  testWidgets('discarding deletes the draft and goes home', (tester) async {
    drafts.stored = (
      body: 'Never mind',
      deliverAt: null,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    );
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Discard draft'));
    await tester.pumpAndSettle();
    await tapButton(tester, 'Discard');

    expect(drafts.stored, isNull);
    expect(repository.calls, isEmpty);
    expect(find.byType(UpcomingMessagesList), findsOneWidget);
  });

  testWidgets('cancelling discard keeps the draft', (tester) async {
    drafts.stored = (
      body: 'Keep me',
      deliverAt: null,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    );
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Discard draft'));
    await tester.pumpAndSettle();
    await tapButton(tester, 'Keep');

    expect(drafts.stored?.body, 'Keep me');
    expect(find.text('Keep me'), findsOneWidget);
  });

  testWidgets('a failed save shows the error and keeps the draft', (
    tester,
  ) async {
    repository.error = const UnexpectedError();
    await pumpApp(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Dear me');
    container.read(composeDraftProvider.notifier).setDeliverAt(deliverAt);
    await tapButton(tester, 'Seal…');
    await sew(tester);

    expect(find.text(AppLocalizationsEn().errorUnexpected), findsOneWidget);
    expect(find.byType(ReviewScreen), findsOneWidget);

    await tapButton(tester, 'Edit');
    expect(find.text('Dear me'), findsOneWidget);
    expect(drafts.stored?.body, 'Dear me');
  });

  testWidgets('back and the controls are off while sealing', (tester) async {
    final sealing = repository.sealGate = Completer<void>();
    await reviewLetter(tester);
    await sew(tester);
    expect(find.text('Sealing your message'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ReviewScreen), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(find.text('Edit').hitTestable(), findsNothing);
    expect(find.text('When I choose').hitTestable(), findsNothing);

    sealing.complete();
    await tester.pumpAndSettle();
    expect(find.byType(UpcomingMessagesList), findsOneWidget);
  });

  testWidgets('back works again after a failed save', (tester) async {
    repository.error = const UnexpectedError();
    await pumpApp(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Dear me');
    container.read(composeDraftProvider.notifier).setDeliverAt(deliverAt);
    await tapButton(tester, 'Seal…');
    await sew(tester);
    expect(find.byType(ReviewScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ReviewScreen), findsNothing);
    expect(find.byType(ComposeScreen), findsOneWidget);
  });

  testWidgets('a failed local save says the draft is not saved', (
    tester,
  ) async {
    drafts.saveError = Exception('disk full');
    await pumpApp(tester);
    expect(find.textContaining('saved on this device only'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Dear me');
    await tester.pump(draftSaveDelay);
    await tester.pump();
    // In the bar, so no scrolling is needed to see it.
    expect(
      find.descendant(
        of: find.byType(ComposeBar),
        matching: find.textContaining('Not saved on this device'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('saved on this device only'), findsNothing);

    drafts.saveError = null;
    await tester.enterText(find.byType(TextFormField).first, 'Dear me!');
    await tester.pump(draftSaveDelay);
    expect(find.textContaining('saved on this device only'), findsOneWidget);
  });

  testWidgets('backgrounding the app saves a pending edit', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Dear me');
    expect(drafts.stored, isNull);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();

    expect(drafts.stored?.body, 'Dear me');
  });
}
