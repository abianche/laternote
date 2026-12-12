import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/localization.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/ui/app_icon.dart';
import 'package:laternote/features/settings/data/app_version.dart';
import 'package:laternote/features/settings/presentation/version_tile.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    ThemeMode mode = ThemeMode.light,
    List overrides = const [],
  }) async {
    LicenseRegistry.addLicense(
      () => Stream.value(
        const LicenseEntryWithLineBreaks(['some_package'], 'Do as you like.'),
      ),
    );
    addTearDown(LicenseRegistry.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...overrides],
        child: MaterialApp(
          title: 'Laternote',
          theme: appTheme,
          darkTheme: appDarkTheme,
          themeMode: mode,
          locale: locale,
          supportedLocales: appSupportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const Scaffold(body: VersionTile()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  final loaded = appVersionProvider.overrideWithValue(
    const AsyncData((version: '1.2.3', build: '45')),
  );
  final unavailable = appVersionProvider.overrideWithValue(
    AsyncError(Exception('boom'), StackTrace.empty),
  );

  testWidgets('shows the platform version name and build number', (
    tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'Laternote',
      packageName: 'app.laternote',
      version: '1.2.3',
      buildNumber: '45',
      buildSignature: '',
    );
    await pump(tester);

    expect(find.text('Version'), findsOneWidget);
    expect(find.text('1.2.3 (45)'), findsOneWidget);
  });

  testWidgets('is localized in Italian', (tester) async {
    await pump(
      tester,
      locale: const Locale('it'),
      overrides: [
        appVersionProvider.overrideWithValue(
          const AsyncData((version: '1.0.0', build: '2')),
        ),
      ],
    );

    expect(find.text('Versione'), findsOneWidget);
    expect(find.text('1.0.0 (2)'), findsOneWidget);

    await tap(tester, 'Versione');

    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets('says when the version cannot be read', (tester) async {
    await pump(tester, overrides: [unavailable]);

    expect(find.text('Unavailable'), findsOneWidget);
  });

  for (final (mode, theme) in [
    (ThemeMode.light, appTheme),
    (ThemeMode.dark, appDarkTheme),
  ]) {
    testWidgets('tapping opens the license page, ${mode.name}', (tester) async {
      await pump(tester, mode: mode, overrides: [loaded]);

      await tap(tester, 'Version');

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

  testWidgets('opens the license page without a readable version', (
    tester,
  ) async {
    await pump(tester, overrides: [unavailable]);

    await tap(tester, 'Version');

    expect(find.byType(LicensePage), findsOneWidget);
    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.text('some_package'), findsOneWidget);
  });
}
