import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/localization.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/flavor.dart';
import 'package:laternote/features/app_lock/data/app_lock_repository.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/settings/data/app_version.dart';
import 'package:laternote/features/settings/data/appearance_repository.dart';
import 'package:laternote/features/settings/presentation/settings_screen.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_lock/fake_app_lock_repository.dart';
import '../../notifications/fake_local_notifications_repository.dart';
import '../fake_appearance_repository.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    ThemeMode mode = ThemeMode.light,
    bool development = false,
  }) async {
    // Tall enough that the list builds every row.
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          if (development) isDevelopmentProvider.overrideWithValue(true),
          appLockRepositoryProvider.overrideWithValue(
            FakeAppLockRepository(),
          ),
          localNotificationsRepositoryProvider.overrideWithValue(
            FakeLocalNotificationsRepository(),
          ),
          appearanceRepositoryProvider.overrideWithValue(
            FakeAppearanceRepository(),
          ),
          appVersionProvider.overrideWithValue(
            const AsyncData((version: '1.2.3', build: '45')),
          ),
        ],
        child: MaterialApp(
          theme: appTheme,
          darkTheme: appDarkTheme,
          themeMode: mode,
          locale: locale,
          supportedLocales: appSupportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final headers = find.descendant(
    of: find.byType(ListView),
    matching: find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.header == true,
    ),
  );

  Finder header(String text) =>
      find.descendant(of: headers, matching: find.text(text));

  // Every row is a ListTile except the made-by line.
  Finder tileFinder(String text) {
    final tile = find.widgetWithText(ListTile, text);
    return tile.evaluate().isEmpty ? find.text(text) : tile;
  }

  void expectSections(
    WidgetTester tester,
    List<(String, List<String>)> sections,
  ) {
    expect(headers, findsNWidgets(sections.length));
    final order = <Finder>[
      for (final (title, tiles) in sections) ...[
        header(title),
        for (final tile in tiles) tileFinder(tile),
      ],
    ];
    var previous = double.negativeInfinity;
    for (final finder in order) {
      expect(finder, findsOneWidget);
      final y = tester.getTopLeft(finder).dy;
      expect(y, greaterThan(previous));
      previous = y;
    }
  }

  testWidgets('groups the tiles under their headers', (tester) async {
    await pump(tester);

    expectSections(tester, [
      ('Writing', ['Notifications', 'Writing prompts']),
      ('Appearance', ['Appearance']),
      (
        'Your letters',
        [
          'App lock',
          'Export letters',
          'Import letters',
          'Open a letter file',
          'Backup folder',
        ],
      ),
      (
        'About',
        [
          'How Laternote works',
          'Privacy & data',
          'Version',
          'Made by Althenos',
        ],
      ),
    ]);
  });

  testWidgets('shows the headers in Italian and in the dark theme', (
    tester,
  ) async {
    await pump(tester, locale: const Locale('it'), mode: ThemeMode.dark);

    expectSections(tester, [
      ('Scrittura', ['Notifiche', 'Spunti di scrittura']),
      ('Aspetto', ['Aspetto']),
      (
        'Le tue lettere',
        [
          'Blocco dell\'app',
          'Esporta lettere',
          'Importa lettere',
          'Apri il file di una lettera',
          'Cartella di backup',
        ],
      ),
      (
        'Informazioni',
        [
          'Come funziona Laternote',
          'Privacy e dati',
          'Versione',
          'Fatto da Althenos',
        ],
      ),
    ]);
  });

  testWidgets('a development build ends with its own rows', (tester) async {
    await pump(tester, development: true);

    expect(headers, findsNWidgets(5));
    final order = [
      tileFinder('Made by Althenos'),
      header('Development'),
      tileFinder('Add sample letters'),
      tileFinder('Delete all letters'),
    ];
    for (final (i, finder) in order.indexed.skip(1)) {
      expect(
        tester.getTopLeft(finder).dy,
        greaterThan(tester.getTopLeft(order[i - 1]).dy),
      );
    }
  });

  testWidgets('a build that is not development has none of them', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Development'), findsNothing);
    expect(find.text('Add sample letters'), findsNothing);
    expect(find.text('Delete all letters'), findsNothing);
  });

  testWidgets('headers are announced as headings and use the theme', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);

    expect(
      tester.getSemantics(header('About')),
      matchesSemantics(label: 'About', isHeader: true),
    );
    final style = tester.widget<Text>(header('About')).style;
    final context = tester.element(header('About'));
    expect(style?.color, Theme.of(context).colorScheme.primary);
    handle.dispose();
  });
}
