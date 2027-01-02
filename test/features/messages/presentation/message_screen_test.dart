import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/ui/envelope.dart';
import 'package:laternote/core/ui/yarn_ball.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/application/inbox.dart';
import 'package:laternote/features/messages/data/available_message.dart';
import 'package:laternote/features/messages/data/letter_file_repository.dart';
import 'package:laternote/features/messages/data/letter_pdf.dart';
import 'package:laternote/features/messages/data/letter_print_repository.dart';
import 'package:laternote/features/messages/data/letter_voice_repository.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/presentation/letter_image.dart';
import 'package:laternote/features/messages/presentation/letter_place.dart';
import 'package:laternote/features/messages/presentation/message_screen.dart';
import 'package:laternote/features/messages/presentation/voice_message.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/notifications/presentation/ready_notification_text.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:laternote/l10n/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';

import '../../notifications/fake_local_notifications_repository.dart';
import '../fake_letter_file_repository.dart';
import '../fake_letter_print_repository.dart';
import '../fake_letter_voice_repository.dart';
import '../fake_messages_repository.dart';

void main() {
  late FakeMessagesRepository repository;

  Future<void> pump(
    WidgetTester tester, {
    List<Override> extra = const [],
    bool animations = true,
  }) => tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        messagesRepositoryProvider.overrideWithValue(repository),
        deviceTimezoneProvider.overrideWithValue(
          const AsyncData('Europe/Rome'),
        ),
        ...extra,
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: !animations),
          child: child!,
        ),
        home: const MessageScreen(id: 'm1'),
      ),
    ),
  );

  setUp(() => repository = FakeMessagesRepository());

  testWidgets('shows the text and its dates, and records the open', (
    tester,
  ) async {
    repository.available.add(
      AvailableMessage(
        id: 'm1',
        body: 'Dear future me',
        scheduledFor: DateTime(2030, 6, 1, 9),
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029, 12, 24),
        openedAt: null,
      ),
    );
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('Dear future me'), findsOneWidget);
    expect(find.text('Written on Monday, December 24, 2029'), findsOneWidget);
    expect(
      find.text('Set to open Saturday, June 1, 2030 at 9:00 AM'),
      findsOneWidget,
    );
    expect(find.textContaining('Europe/Rome'), findsNothing);
    expect(find.textContaining('Arrived'), findsNothing);
    expect(repository.opened, ['m1']);
  });

  testWidgets('a letter opened when chosen shows its note and when it was '
      'opened', (tester) async {
    repository.available.add(
      AvailableMessage(
        id: 'm1',
        body: 'Cheer up',
        scheduledFor: DateTime(2030, 6, 1, 9),
        openWhen: 'Open when you feel sad',
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029, 12, 24),
        openedAt: null,
      ),
    );
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('Open when you feel sad'), findsOneWidget);
    expect(
      find.text('Opened Saturday, June 1, 2030 at 9:00 AM'),
      findsOneWidget,
    );
    expect(find.textContaining('Europe/Rome'), findsNothing);
    expect(find.textContaining('Set to open'), findsNothing);
  });

  testWidgets('shows the attached image with the text', (tester) async {
    final image = Uint8List.fromList([1, 2, 3]);
    repository.available.add(
      released('m1', openedAt: DateTime(2030, 1, 2), image: image),
    );
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('Body of m1'), findsOneWidget);
    final shown = tester.widget<LetterImage>(find.byType(LetterImage));
    expect(shown.image, image);
    expect(shown.onRemove, isNull);
  });

  testWidgets('a letter without an image shows none', (tester) async {
    repository.available.add(released('m1', openedAt: DateTime(2030, 1, 2)));
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('Body of m1'), findsOneWidget);
    expect(find.byType(LetterImage), findsNothing);
  });

  group('voice message', () {
    late FakeLetterVoiceRepository voice;
    final audio = Uint8List.fromList([1, 2, 3]);

    Future<void> open(WidgetTester tester) async {
      voice = FakeLetterVoiceRepository();
      repository.available.add(
        released('m1', openedAt: DateTime(2030, 1, 2), audio: audio),
      );
      await pump(
        tester,
        extra: [letterVoiceRepositoryProvider.overrideWithValue(voice)],
      );
      await tester.pumpAndSettle();
    }

    testWidgets('plays, pauses and starts over at the end', (tester) async {
      await open(tester);
      expect(voice.playback, isNull, reason: 'loaded only when played');

      await tester.tap(find.byTooltip('Play voice message'));
      await tester.pumpAndSettle();
      final playback = voice.playback!;
      expect(playback.audio, audio);
      playback.positionEvents.add(const Duration(seconds: 12));
      await tester.pumpAndSettle();
      expect(find.text('0:12 / 1:05'), findsOneWidget);
      expect(
        tester.widget<PlaybackYarn>(find.byType(PlaybackYarn)).value,
        12 / 65,
      );

      await tester.tap(find.byTooltip('Pause voice message'));
      await tester.pumpAndSettle();
      expect(playback.playing, isFalse);
      expect(find.text('0:12 / 1:05'), findsOneWidget);

      await tester.tap(find.byTooltip('Play voice message'));
      await tester.pumpAndSettle();
      playback.completionEvents.add(null);
      await tester.pumpAndSettle();
      expect(find.text('0:00 / 1:05'), findsOneWidget);
      expect(find.byTooltip('Play voice message'), findsOneWidget);
      expect(voice.opens, 1);
    });

    testWidgets('its button is labelled for screen readers', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester);

      expect(
        tester.getSemantics(find.byType(VoiceButton)),
        isSemantics(
          tooltip: 'Play voice message',
          isButton: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    final thread = find.byType(PlaybackYarn);

    /// Opens the letter and plays 12 of its 65 seconds.
    Future<FakeVoicePlayback> playSome(WidgetTester tester) async {
      await open(tester);
      await tester.ensureVisible(find.byType(VoiceMessage));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Play voice message'));
      await tester.pumpAndSettle();
      voice.playback!.positionEvents.add(const Duration(seconds: 12));
      await tester.pumpAndSettle();
      return voice.playback!;
    }

    testWidgets('the thread does nothing before the first play', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(thread);
      await tester.drag(thread, const Offset(80, 0));
      await tester.pumpAndSettle();

      expect(voice.opens, 0);
      expect(find.textContaining('/ 1:05'), findsNothing);
      expect(find.bySemanticsLabel('Playback position'), findsNothing);
    });

    testWidgets('a tap on the thread moves there', (tester) async {
      final playback = await playSome(tester);
      expect(tester.getSize(thread).height, greaterThanOrEqualTo(48));
      await tester.tap(thread);
      await tester.pumpAndSettle();

      expect(playback.seeks, [playback.duration * 0.5]);
      expect(playback.playing, isTrue);
      expect(find.text('0:32 / 1:05'), findsOneWidget);
    });

    testWidgets('the button follows the finger, then seeks once', (
      tester,
    ) async {
      final playback = await playSome(tester);
      final box = tester.getRect(thread);
      final finger = await tester.startGesture(box.centerLeft);
      await finger.moveTo(box.center - const Offset(30, 0));
      await finger.moveTo(box.center);
      await tester.pump();
      expect(find.text('0:32 / 1:05'), findsOneWidget);

      playback.positionEvents.add(const Duration(seconds: 13));
      await tester.pumpAndSettle();
      expect(find.text('0:32 / 1:05'), findsOneWidget);
      expect(playback.seeks, isEmpty);

      await finger.up();
      await tester.pumpAndSettle();
      expect(playback.seeks, [playback.duration * 0.5]);

      // Past the left end.
      await tester.dragFrom(box.center, Offset(-box.width, 0));
      await tester.pumpAndSettle();
      expect(playback.seeks.skip(1), [Duration.zero]);
      expect(find.text('0:00 / 1:05'), findsOneWidget);
    });

    testWidgets('dragging down from the thread scrolls the page', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 300);
      addTearDown(tester.view.reset);
      final playback = await playSome(tester);
      await tester.ensureVisible(thread);
      await tester.pumpAndSettle();
      final top = tester.getTopLeft(thread).dy;
      await tester.drag(thread, const Offset(0, 60));
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(thread).dy, greaterThan(top));
      expect(playback.seeks, isEmpty);
    });

    testWidgets('a failed seek says so', (tester) async {
      final playback = await playSome(tester);
      playback.seekError = const PlaybackError();
      await tester.tap(thread);
      await tester.pumpAndSettle();

      expect(find.text("Couldn't play the voice message."), findsOneWidget);
      expect(find.text('0:12 / 1:05'), findsOneWidget);
    });

    testWidgets('screen readers move in steps', (tester) async {
      final semantics = tester.ensureSemantics();
      final playback = await playSome(tester);
      final slider = find.semantics.byLabel('Playback position');
      expect(
        slider,
        isSemantics(
          isSlider: true,
          value: '0:12 of 1:05',
          increasedValue: '0:17 of 1:05',
          decreasedValue: '0:07 of 1:05',
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );

      tester.semantics.increase(slider);
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        tester.semantics.decrease(slider);
        await tester.pumpAndSettle();
      }
      expect(playback.seeks.map((s) => s.inSeconds), [17, 12, 7, 2, 0]);
      expect(
        slider,
        isSemantics(value: '0:00 of 1:05', hasDecreaseAction: false),
      );

      playback.positionEvents.add(const Duration(seconds: 62));
      await tester.pumpAndSettle();
      expect(
        slider,
        isSemantics(value: '1:02 of 1:05', hasIncreaseAction: false),
      );
      semantics.dispose();
    });

    testWidgets('screen readers never step to the end', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester);
      voice.duration = const Duration(seconds: 65, milliseconds: 100);
      await tester.tap(find.byTooltip('Play voice message'));
      await tester.pumpAndSettle();
      final slider = find.semantics.byLabel('Playback position');

      voice.playback!.positionEvents.add(const Duration(seconds: 60));
      await tester.pumpAndSettle();
      expect(slider, isSemantics(hasIncreaseAction: false));

      voice.playback!.positionEvents.add(const Duration(seconds: 59));
      await tester.pumpAndSettle();
      tester.semantics.increase(slider);
      await tester.pumpAndSettle();
      expect(voice.playback!.seeks, [const Duration(seconds: 64)]);
      semantics.dispose();
    });

    testWidgets('fits a small screen with large text', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final playback = await playSome(tester);
      await tester.ensureVisible(thread);
      await tester.tap(thread);
      await tester.pumpAndSettle();

      expect(playback.seeks, hasLength(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('stops when the letter is closed', (tester) async {
      await open(tester);
      await tester.tap(find.byTooltip('Play voice message'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();

      expect(voice.playback!.closed, isTrue);
    });

    testWidgets('pauses in the background', (tester) async {
      await open(tester);
      await tester.tap(find.byTooltip('Play voice message'));
      await tester.pumpAndSettle();

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(voice.playback!.playing, isFalse);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    testWidgets('says so each time it cannot be played', (tester) async {
      await open(tester);
      voice.playError = const PlaybackError();

      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byTooltip('Play voice message'));
        await tester.pumpAndSettle();
        expect(find.text("Couldn't play the voice message."), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
      }
    });

    testWidgets('a letter without one shows none', (tester) async {
      repository.available.add(released('m1', openedAt: DateTime(2030, 1, 2)));
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.byType(VoiceMessage), findsNothing);
    });
  });

  testWidgets('shows the place above the text', (tester) async {
    final semantics = tester.ensureSemantics();
    repository.available.add(
      released('m1', openedAt: DateTime(2030, 1, 2), place: 'Turin'),
    );
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('Turin'), findsOneWidget);
    expect(find.bySemanticsLabel('Written from Turin'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Turin')).dy,
      lessThan(tester.getTopLeft(find.text('Body of m1')).dy),
    );
    semantics.dispose();
  });

  testWidgets('a letter without a place shows none', (tester) async {
    repository.available.add(released('m1', openedAt: DateTime(2030, 1, 2)));
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.byType(LetterPlace), findsNothing);
  });

  testWidgets('shows progress while opening', (tester) async {
    await pump(
      tester,
      extra: [
        openedMessageProvider(
          'm1',
        ).overrideWith((_) => Completer<AvailableMessage?>().future),
      ],
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('a message that is not available says so', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('isn\'t available'), findsOneWidget);
  });

  testWidgets('an error offers retry', (tester) async {
    repository.error = const UnexpectedError();
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text(AppLocalizationsEn().errorUnexpected), findsOneWidget);

    repository.error = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.textContaining('isn\'t available'), findsOneWidget);
  });

  group('the envelope', () {
    AvailableMessage letter({DateTime? openedAt}) => AvailableMessage(
      id: 'm1',
      body: 'Dear future me',
      scheduledFor: DateTime(2030, 6, 1, 9),
      timezone: 'Europe/Rome',
      createdAt: DateTime(2029, 12, 24),
      openedAt: openedAt,
    );
    const opening = 'Opening the envelope. Tap to skip.';

    testWidgets('opens on first read, then shows the letter', (tester) async {
      repository.available.add(letter());
      await pump(tester);
      await tester.pump();

      expect(find.bySemanticsLabel(opening), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.byType(Envelope), findsNothing);
      expect(find.text('Dear future me'), findsOneWidget);
    });

    testWidgets('the place shows only once the envelope is open', (
      tester,
    ) async {
      repository.available.add(
        released('m1', place: 'On the balcony, Turin'),
      );
      await pump(tester);
      await tester.pump();

      // The letter waits, transparent, behind the envelope.
      double placeOpacity() => tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.text('On the balcony, Turin'),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      expect(find.byType(Envelope), findsOneWidget);
      expect(placeOpacity(), 0);

      await tester.pumpAndSettle();
      expect(find.byType(Envelope), findsNothing);
      expect(placeOpacity(), 1);
    });

    testWidgets('a tap skips the opening', (tester) async {
      repository.available.add(letter());
      await pump(tester);
      await tester.pump();

      await tester.tap(find.byType(Envelope));
      await tester.pump();

      expect(find.byType(Envelope), findsNothing);
    });

    testWidgets('a message already read shows the letter at once', (
      tester,
    ) async {
      repository.available.add(letter(openedAt: DateTime(2030, 6, 2)));
      await pump(tester);
      await tester.pump();

      expect(find.byType(Envelope), findsNothing);
      expect(find.text('Dear future me'), findsOneWidget);
    });

    testWidgets('no opening when the OS turns animations off', (tester) async {
      repository.available.add(letter());
      await pump(tester, animations: false);
      await tester.pump();

      expect(find.byType(Envelope), findsNothing);
      expect(repository.opened, ['m1']);
    });
  });

  group('print or save as PDF', () {
    const action = 'Print or save as PDF';
    late FakeLetterFileRepository files;
    late FakeLetterPrintRepository printer;

    setUp(() {
      files = FakeLetterFileRepository();
      printer = FakeLetterPrintRepository();
    });

    Future<void> open(WidgetTester tester) async {
      await pump(
        tester,
        extra: [
          letterFileRepositoryProvider.overrideWithValue(files),
          letterPrintRepositoryProvider.overrideWithValue(printer),
        ],
      );
      await tester.pumpAndSettle();
    }

    /// Picks [target] in the sheet and waits for the PDF, which is drawn and
    /// compressed outside the test's fake time.
    Future<void> export(WidgetTester tester, String target) async {
      await tester.tap(find.byTooltip(action));
      await tester.pumpAndSettle();
      await tester.tap(find.text(target));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byTooltip('Preparing the PDF…'), findsOneWidget);
      for (
        var i = 0;
        i < 200 && find.byTooltip(action).evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      expect(find.byTooltip(action), findsOneWidget);
      await tester.pump();
    }

    testWidgets('prints on the paper of the device country', (tester) async {
      tester.platformDispatcher.localeTestValue = const Locale('en', 'US');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      repository.available.add(released('m1', openedAt: DateTime(2030, 1, 2)));
      await open(tester);

      await export(tester, 'Print');

      expect(printer.printed.single.paper, PaperSize.usLetter);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('shares', (tester) async {
      repository.available.add(released('m1', openedAt: DateTime(2030, 1, 2)));
      await open(tester);

      await export(tester, 'Share');

      expect(files.shared.single.type, LetterFileType.pdf);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('saves and says so', (tester) async {
      repository.available.add(released('m1', openedAt: DateTime(2030, 1, 2)));
      await open(tester);

      await export(tester, 'Save to device');

      expect(files.saved.single.type, LetterFileType.pdf);
      expect(find.text('PDF saved'), findsOneWidget);
    });

    testWidgets('a failure is shown', (tester) async {
      printer.error = const UnexpectedError();
      repository.available.add(released('m1', openedAt: DateTime(2030, 1, 2)));
      await open(tester);

      await export(tester, 'Print');

      expect(find.text(AppLocalizationsEn().errorUnexpected), findsOneWidget);
    });

    testWidgets('is not offered for a sealed letter', (tester) async {
      // Sealed letters aren't available to the screen.
      await open(tester);

      expect(find.byTooltip(action), findsNothing);
    });
  });

  group('delete', () {
    Future<void> openFromHome(WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            messagesRepositoryProvider.overrideWithValue(repository),
            deviceTimezoneProvider.overrideWithValue(
              const AsyncData('Europe/Rome'),
            ),
            localNotificationsRepositoryProvider.overrideWithValue(
              FakeLocalNotificationsRepository(),
            ),
            readyNotificationTextProvider.overrideWithValue(
              (title: 'Ready', body: 'Tap', channelName: 'Ready'),
            ),
          ],
          child: MaterialApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: GoRouter(
              initialLocation: '/messages/m1',
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, _) => const Scaffold(body: Text('Home')),
                  routes: [
                    GoRoute(
                      path: 'messages/:id',
                      builder: (_, state) =>
                          MessageScreen(id: state.pathParameters['id']!),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
    }

    setUp(
      () => repository.available.add(
        released('m1', openedAt: DateTime(2030, 1, 5)),
      ),
    );

    testWidgets('warns it is permanent and leaves copies alone', (
      tester,
    ) async {
      await openFromHome(tester);

      expect(find.text('Delete this letter?'), findsOneWidget);
      expect(
        find.text(AppLocalizationsEn().messageDeleteContent),
        findsOneWidget,
      );
      expect(
        AppLocalizationsEn().messageDeleteContent,
        allOf(contains("can't be undone"), contains('backups')),
      );
    });

    testWidgets('deletes once confirmed and goes home', (tester) async {
      await openFromHome(tester);

      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(repository.deleted, ['m1']);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Letter deleted.'), findsOneWidget);
    });

    testWidgets('cancel keeps the letter open', (tester) async {
      await openFromHome(tester);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(repository.deleted, isEmpty);
      expect(find.text('Body of m1'), findsOneWidget);
    });

    testWidgets('a failure keeps the letter open and says why', (
      tester,
    ) async {
      repository.deleteOpenedError = const UnexpectedError();
      await openFromHome(tester);

      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Body of m1'), findsOneWidget);
      expect(find.text(AppLocalizationsEn().errorUnexpected), findsOneWidget);
    });

    testWidgets('is not offered for a sealed letter', (tester) async {
      repository.available.clear();
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.byTooltip('Delete'), findsNothing);
    });
  });

  testWidgets('a received letter says who it is from', (tester) async {
    repository.available.add(
      released('m1', openedAt: DateTime(2030, 1, 2), sender: 'Alessio'),
    );
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('From Alessio'), findsOneWidget);
  });

  testWidgets('the user\'s own letter names no sender', (tester) async {
    repository.available.add(released('m1', openedAt: DateTime(2030, 1, 2)));
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('From '), findsNothing);
  });
}
