import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/ui/letter_paper.dart';
import 'package:laternote/features/messages/presentation/voice_message.dart';
import 'package:material_ui/material_ui.dart';

import '../../tool/screenshots/devices.dart';
import '../../tool/screenshots/sample_app.dart';

void main() {
  // The test font is much wider, so less would fit than on a device.
  setUpAll(() async {
    for (final family in ['Fredoka', 'Caveat']) {
      final font = FontLoader(family)
        ..addFont(rootBundle.load('assets/fonts/$family.ttf'));
      await font.load();
    }
  });

  // The sealed letter without a date is below the fold on the shortest size.
  const shown = {
    'en': {
      '1-message': ['On the balcony', 'Be proud of how far', 'Voice message'],
      '2-reply': ['Did it survive', 'Replied 1 year later', 'for nothing'],
      '3-compose': ['fresh pasta', 'Grandma’s kitchen'],
      '4-review': ['fresh pasta', 'November 28, 2027', 'Slide the needle'],
      '5-sealed': ['Open whenever you like', 'Dec 10, 2026'],
      '6-capsule': ['Anna and Luca’s wedding', 'From Grandma', 'From Tom'],
      '7-inbox': ['Arrived Nov 27, 2026', 'By year written'],
      '8-dark': ['Open whenever you like', 'Dec 10, 2026'],
    },
    'it': {
      '1-message': ['Sul balcone', 'Guarda quanta strada', 'Messaggio vocale'],
      '2-reply': ['sopravvissuto', 'scritta 1 anno dopo', 'per niente'],
      '3-compose': ['pasta fresca', 'La cucina della nonna'],
      '4-review': ['pasta fresca', '28 novembre 2027', 'Fai scorrere'],
      '5-sealed': ['Da aprire quando vuoi', '10 dic 2026'],
      '6-capsule': ['Matrimonio di Anna e Luca', 'Da Nonna', 'Da Tommaso'],
      '7-inbox': [
        'Arrivato il 27 nov 2026',
        'Per anno di scrittura',
      ],
      '8-dark': ['Da aprire quando vuoi', '10 dic 2026'],
    },
  };

  for (final MapEntry(key: language, value: screens) in shown.entries) {
    testWidgets('every screenshot screen shows its sample, $language', (
      tester,
    ) async {
      tester.platformDispatcher.localesTestValue = [Locale(language)];
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      // The shortest store size, so everything checked fits in every screenshot.
      const ratio = 420 / 160;
      const bars = FakeViewPadding(top: 24 * ratio, bottom: 24 * ratio);
      tester.view
        ..devicePixelRatio = ratio
        ..physicalSize = const Size(1080, 1920)
        ..padding = bars
        ..viewPadding = bars;
      addTearDown(tester.view.reset);
      final sample = (await tester.runAsync(() => sampleApp(language)))!;
      await tester.pumpWidget(sample.app);

      expect(sampleScreens.keys, screens.keys);
      for (final MapEntry(key: name, value: screen) in sampleScreens.entries) {
        tester.platformDispatcher.platformBrightnessTestValue = screen.dark
            ? Brightness.dark
            : Brightness.light;
        await tester.runAsync(() => sample.show(name));
        await tester.pumpAndSettle();
        for (final text in screens[name]!) {
          final found = find.textContaining(text);
          expect(found, findsOneWidget, reason: '$name: $text');
          expect(found.hitTestable(), findsOneWidget, reason: '$name: $text');
          expect(
            Theme.of(tester.element(found)).brightness,
            screen.dark ? Brightness.dark : Brightness.light,
            reason: name,
          );
        }
        if (name == '1-message') {
          // The voice message ends the letter, clear of the gesture handle,
          // whose top is about 15 from the bottom.
          expect(
            tester.getBottomLeft(find.byType(VoiceMessage)).dy,
            lessThan(1920 / ratio - 16),
            reason: name,
          );
        }
        if (name == '2-reply') {
          // So does the reply here.
          expect(
            tester.getBottomLeft(find.byType(LetterPaper).last).dy,
            lessThan(1920 / ratio - 16),
            reason: name,
          );
        }
      }

      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(sample.close);
    });
  }

  test('the 96 screenshots are the only ones in the store folders', () {
    final paths = [
      for (final device in [...androidDevices, ...iosDevices])
        for (final language in ['en', 'it'])
          for (final name in sampleScreens.keys) device.path(language, name),
    ];

    expect(paths.toSet(), hasLength(96));
    expect(paths.where((path) => !File(path).existsSync()), isEmpty);
    for (final device in [...androidDevices, ...iosDevices]) {
      expect(device.strays(paths), isEmpty);
    }
  });

  test('the status bar time carries milliseconds and an offset', () {
    expect(
      statusBarTime(DateTime(2026, 11, 28, 9, 41)),
      matches(r'^2026-11-28T09:41:00\.000[+-]\d\d:\d\d$'),
    );
  });
}
