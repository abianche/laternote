import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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

  const shown = {
    'en': {
      '1-message': ['On the balcony', 'Be proud of how far', 'Voice message'],
      '2-compose': ['fresh pasta', 'Grandma’s kitchen'],
      '3-review': ['fresh pasta', 'November 28, 2027', 'Seal message'],
      '4-sealed': ['Nov 8, 2026', 'From Grandma', 'Open when you miss home'],
      '5-inbox': ['Arrived Nov 27, 2026', 'Arrived Nov 25, 2026'],
      '6-dark': ['Nov 8, 2026', 'From Grandma', 'Open when you miss home'],
    },
    'it': {
      '1-message': ['Sul balcone', 'Guarda quanta strada', 'Messaggio vocale'],
      '2-compose': ['pasta fresca', 'La cucina della nonna'],
      '3-review': ['pasta fresca', '28 novembre 2027', 'Sigilla messaggio'],
      '4-sealed': ['8 nov 2026', 'Da Nonna', 'Apri quando ti manca casa'],
      '5-inbox': [
        'Arrivato il 27 nov 2026',
        'Arrivato il 25 nov 2026',
      ],
      '6-dark': ['8 nov 2026', 'Da Nonna', 'Apri quando ti manca casa'],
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
        sample.router.go(screen.route);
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
      }

      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(sample.close);
    });
  }

  test('the 72 screenshots are the only ones in the store folders', () {
    final paths = [
      for (final device in [...androidDevices, ...iosDevices])
        for (final language in ['en', 'it'])
          for (final name in sampleScreens.keys) device.path(language, name),
    ];

    expect(paths.toSet(), hasLength(72));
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
