import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/localization.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/ui/app_icon.dart';
import 'package:laternote/features/settings/data/app_version.dart';
import 'package:laternote/features/settings/presentation/licenses_tile.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    ThemeMode mode = ThemeMode.light,
    AsyncValue<AppVersion> version = const AsyncData((
      version: '1.2.3',
      build: '45',
    )),
  }) async {
    LicenseRegistry.addLicense(
      () => Stream.value(
        const LicenseEntryWithLineBreaks(['some_package'], 'Do as you like.'),
      ),
    );
    addTearDown(LicenseRegistry.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appVersionProvider.overrideWithValue(version)],
        child: MaterialApp(
          title: 'Laternote',
          theme: appTheme,
          darkTheme: appDarkTheme,
          themeMode: mode,
          locale: locale,
          supportedLocales: appSupportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: const Scaffold(body: LicensesTile()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  for (final (mode, theme) in [
    (ThemeMode.light, appTheme),
    (ThemeMode.dark, appDarkTheme),
  ]) {
    testWidgets('tapping opens the license page, ${mode.name}', (tester) async {
      await pump(tester, mode: mode);

      await tap(tester, 'Open-source licenses');

      expect(find.byType(LicensePage), findsOneWidget);
      expect(find.text('Laternote'), findsOneWidget);
      expect(find.text('1.2.3 (45)'), findsOneWidget);
      expect(find.byType(AppIcon), findsOneWidget);
      final list = find.ancestor(
        of: find.text('some_package'),
        matching: find.byType(Material),
      );
      expect(
        tester.widget<Material>(list.first).color,
        theme.colorScheme.surface,
      );

      await tap(tester, 'some_package');
      expect(find.text('Do as you like.'), findsOneWidget);
    });
  }

  testWidgets('opens without a readable version', (tester) async {
    await pump(
      tester,
      version: AsyncError(Exception('boom'), StackTrace.empty),
    );

    await tap(tester, 'Open-source licenses');

    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.text('some_package'), findsOneWidget);
  });

  testWidgets('is localized in Italian', (tester) async {
    await pump(tester, locale: const Locale('it'));

    await tap(tester, 'Licenze open source');

    expect(find.byType(LicensePage), findsOneWidget);
  });
}
