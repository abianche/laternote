import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../tool/screenshots/devices.dart';
import '../../tool/screenshots/sample_app.dart';

void main() {
  const shown = {
    'en': {
      '1-inbox': 'Arrived Nov 27, 2026',
      '2-message': 'Be proud of how far you came.',
      '3-compose': 'fresh pasta',
      '4-sealed': 'Sealed on Nov 8, 2026',
    },
    'it': {
      '1-inbox': 'Arrivato il 27 nov 2026',
      '2-message': 'Guarda quanta strada hai fatto.',
      '3-compose': 'pasta fresca',
      '4-sealed': 'Sigillato il 8 nov 2026',
    },
  };

  for (final MapEntry(key: language, value: screens) in shown.entries) {
    testWidgets('every screenshot screen shows its sample, $language', (
      tester,
    ) async {
      tester.platformDispatcher.localesTestValue = [Locale(language)];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      final sample = (await tester.runAsync(() => sampleApp(language)))!;
      await tester.pumpWidget(sample.app);

      expect(sampleScreens.keys, screens.keys);
      for (final MapEntry(key: name, value: route) in sampleScreens.entries) {
        sample.router.go(route);
        await tester.pumpAndSettle();
        expect(
          find.textContaining(screens[name]!),
          findsOneWidget,
          reason: name,
        );
      }

      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(sample.close);
    });
  }

  test('the 48 screenshots replace the ones in the store folders', () {
    final paths = [
      for (final device in [...androidDevices, ...iosDevices])
        for (final language in ['en', 'it'])
          for (final name in sampleScreens.keys) device.path(language, name),
    ];

    expect(paths.toSet(), hasLength(48));
    expect(paths.where((path) => !File(path).existsSync()), isEmpty);
  });

  test('the status bar time carries milliseconds and an offset', () {
    expect(
      statusBarTime(DateTime(2026, 11, 28, 9, 41)),
      matches(r'^2026-11-28T09:41:00\.000[+-]\d\d:\d\d$'),
    );
  });
}
