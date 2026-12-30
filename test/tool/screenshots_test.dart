import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/ui/envelope.dart';
import 'package:laternote/core/ui/growing_scarf.dart';
import 'package:laternote/core/ui/letter_paper.dart';
import 'package:laternote/features/messages/presentation/memory_quilt.dart';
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

  // On taller sizes and tablets more fits, such as what is above the thread and
  // the quilt.
  const shown = {
    'en': {
      '1-reply': [
        'On the balcony',
        'Did it survive',
        'Replied 1 year later',
        'for nothing',
      ],
      '2-sealed': ['today', 'Dec 10, 2026', 'May 5, 2027', '8 waiting'],
      '3-inbox': ['By year written', '2026', '2025', '15 letters'],
      '4-compose': ['fresh pasta', '1:13 of yarn left', '0:47', 'Cut'],
      '5-date': ['Sunday, November 28, 2027', 'in 1 year', 'Morning', 'Done'],
      '6-seal': ['fresh pasta', 'November 28, 2027', 'Slide the needle'],
      '7-capsule': ['Anna and Luca’s wedding', 'From Grandma', 'From Tom'],
      '8-dark': ['at 9:00 AM', 'Aug 24, 2026', 'Give', 'Delete'],
    },
    'it': {
      '1-reply': [
        'Sul balcone',
        'sopravvissuto',
        'scritta 1 anno dopo',
        'per niente',
      ],
      '2-sealed': ['oggi', '10 dic 2026', '5 mag 2027', '8 in attesa'],
      '3-inbox': ['Per anno di scrittura', '2026', '2025', '15 lettere'],
      '4-compose': ['pasta fresca', '1:13 di filo rimasto', '0:47', 'Taglia'],
      '5-date': ['domenica 28 novembre 2027', 'tra 1 anno', 'Mattina', 'Fatto'],
      '6-seal': ['pasta fresca', '28 novembre 2027', 'Fai scorrere'],
      '7-capsule': ['Matrimonio di Anna e Luca', 'Da Nonna', 'Da Tommaso'],
      '8-dark': ['alle 09:00', '24 ago 2026', 'Manda', 'Elimina'],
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
        await sample.show(tester, name);
        expect(find.byType(SnackBar), findsNothing, reason: name);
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
        switch (name) {
          case '1-reply':
            // The reply ends clear of the gesture handle, whose top is about 15
            // from the bottom.
            expect(
              tester.getBottomLeft(find.byType(LetterPaper).last).dy,
              lessThan(1920 / ratio - 16),
            );
          case '3-inbox':
            // Whole strips of two years, a capsule among them.
            expect(
              find
                  .descendant(
                    of: find.byType(MemoryQuilt),
                    matching: find.byType(InkWell),
                  )
                  .hitTestable()
                  .evaluate()
                  .length,
              greaterThan(12),
            );
          case '6-seal':
            // The needle stays where it was left.
            expect(tester.widget<Envelope>(find.byType(Envelope)).sewn, 0.6);
          case '8-dark':
            expect(find.byType(GrowingScarf), findsOneWidget);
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
