import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/features/messages/application/writing_prompts.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/data/draft_repository.dart';
import 'package:laternote/features/messages/data/letter_image_repository.dart';
import 'package:laternote/features/messages/data/letter_voice_repository.dart';
import 'package:laternote/features/messages/data/writing_prompts_repository.dart';
import 'package:laternote/features/messages/presentation/compose_screen.dart';
import 'package:laternote/features/messages/presentation/writing_prompt_card.dart';
import 'package:laternote/features/messages/presentation/writing_prompts_tile.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:laternote/l10n/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_draft_repository.dart';
import '../fake_letter_image_repository.dart';
import '../fake_letter_voice_repository.dart';
import '../fake_writing_prompts_repository.dart';

void main() {
  final l10n = AppLocalizationsEn();
  final prompts = [
    for (var i = 0; i < writingPromptCount; i++) writingPromptText(l10n, i),
  ];
  late FakeDraftRepository drafts;
  late FakeWritingPromptsRepository settings;
  late ProviderContainer container;

  setUp(() {
    drafts = FakeDraftRepository();
    settings = FakeWritingPromptsRepository();
    container = ProviderContainer.test(
      overrides: [
        draftRepositoryProvider.overrideWithValue(drafts),
        letterImageRepositoryProvider.overrideWithValue(
          FakeLetterImageRepository(),
        ),
        letterVoiceRepositoryProvider.overrideWithValue(
          FakeLetterVoiceRepository(),
        ),
        writingPromptsRepositoryProvider.overrideWithValue(settings),
        writingPromptRandomProvider.overrideWithValue(Random(7)),
        clockProvider.overrideWithValue(() => DateTime(2030)),
        deviceTimezoneProvider.overrideWithValue(
          const AsyncData('Europe/Rome'),
        ),
      ],
    );
  });

  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    bool animations = true,
    ThemeData? theme,
  }) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: theme ?? appTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: !animations),
            child: child!,
          ),
          home: home,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The prompt on screen; fails unless exactly one shows.
  String shownPrompt(WidgetTester tester) {
    final shown = prompts.where((p) => find.text(p).evaluate().isNotEmpty);
    expect(shown, hasLength(1));
    return shown.single;
  }

  /// Lets the draft's delayed autosave run.
  Future<void> flushSave(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 3));

  Finder body() => find.byType(TextFormField).first;

  testWidgets('an empty letter shows one prompt, gone after typing', (
    tester,
  ) async {
    await pump(tester, const ComposeScreen());
    shownPrompt(tester);

    await tester.enterText(body(), 'D');
    await tester.pumpAndSettle();
    expect(find.byType(WritingPromptCard), findsNothing);

    // Clearing the text doesn't bring it back.
    await tester.enterText(body(), '');
    await tester.pumpAndSettle();
    expect(find.byType(WritingPromptCard), findsNothing);
    await flushSave(tester);
  });

  testWidgets('the prompt never goes into the letter', (tester) async {
    await pump(tester, const ComposeScreen());
    shownPrompt(tester);

    await tester.enterText(body(), 'Hi');
    await flushSave(tester);

    expect(drafts.stored?.body, 'Hi');
  });

  testWidgets('"Another" shows a different prompt', (tester) async {
    await pump(tester, const ComposeScreen());
    final first = shownPrompt(tester);

    await tester.tap(find.text('Another'));
    await tester.pumpAndSettle();

    expect(shownPrompt(tester), isNot(first));
  });

  testWidgets('dismissing hides it for this letter only', (tester) async {
    await pump(tester, const ComposeScreen());

    await tester.tap(find.byTooltip('Hide the question'));
    await tester.pumpAndSettle();
    expect(find.byType(WritingPromptCard), findsNothing);
    expect(settings.enabled, isTrue);

    // Leaving compose and writing again offers a prompt.
    await pump(tester, const SizedBox());
    await pump(tester, const ComposeScreen());
    shownPrompt(tester);
  });

  testWidgets('a letter that already has text shows no prompt', (
    tester,
  ) async {
    drafts.stored = (
      body: 'Hi',
      deliverAt: null,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    );
    await pump(tester, const ComposeScreen());

    expect(find.byType(WritingPromptCard), findsNothing);
  });

  testWidgets('no prompt when turned off', (tester) async {
    settings.enabled = false;
    await pump(tester, const ComposeScreen());

    expect(find.byType(WritingPromptCard), findsNothing);
  });

  testWidgets('works with animations off', (tester) async {
    await pump(tester, const ComposeScreen(), animations: false);
    final first = shownPrompt(tester);

    await tester.tap(find.text('Another'));
    await tester.pump();
    expect(shownPrompt(tester), isNot(first));

    await tester.enterText(body(), 'D');
    await tester.pump();
    expect(find.byType(WritingPromptCard), findsNothing);
    await flushSave(tester);
  });

  testWidgets('shows in the dark theme', (tester) async {
    await pump(tester, const ComposeScreen(), theme: appDarkTheme);

    shownPrompt(tester);
    expect(find.text('Another'), findsOneWidget);
  });

  group('settings switch', () {
    Future<void> pumpTile(WidgetTester tester) =>
        pump(tester, const Scaffold(body: WritingPromptsTile()));

    bool value(WidgetTester tester) =>
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value;

    testWidgets('is on by default and turns prompts off', (tester) async {
      await pumpTile(tester);
      expect(value(tester), isTrue);

      await tester.tap(find.text('Writing prompts'));
      await tester.pumpAndSettle();

      expect(value(tester), isFalse);
      expect(settings.enabled, isFalse);
    });

    testWidgets('a failed save says so and keeps the choice', (tester) async {
      settings.failSave = true;
      await pumpTile(tester);

      await tester.tap(find.text('Writing prompts'));
      await tester.pumpAndSettle();

      expect(value(tester), isFalse);
      expect(find.text(l10n.errorUnexpected), findsOneWidget);
    });
  });
}
