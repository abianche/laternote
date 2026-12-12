import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/features/settings/data/appearance_repository.dart';
import 'package:laternote/features/settings/presentation/appearance_tile.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_appearance_repository.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    FakeAppearanceRepository repository, {
    Locale locale = const Locale('en'),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appearanceRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('it')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const Scaffold(body: AppearanceTile()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder option(String label) => find.widgetWithText(
    RadioListTile<ThemeMode>,
    label,
  );

  testWidgets('shows the current choice and changes it', (tester) async {
    final repository = FakeAppearanceRepository();
    await pump(tester, repository);
    expect(find.text('System'), findsOneWidget);

    await tap(tester, find.text('Appearance'));
    await tap(tester, option('Dark'));

    expect(find.byType(SimpleDialog), findsNothing);
    expect(find.text('Dark'), findsOneWidget);
    expect(repository.stored, ThemeMode.dark);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('tapping the current choice closes the dialog', (tester) async {
    final repository = FakeAppearanceRepository(stored: ThemeMode.light);
    await pump(tester, repository);

    await tap(tester, find.text('Appearance'));
    await tap(tester, option('Light'));

    expect(find.byType(SimpleDialog), findsNothing);
    expect(repository.stored, ThemeMode.light);
  });

  testWidgets('dismissing the dialog keeps the choice', (tester) async {
    final repository = FakeAppearanceRepository(stored: ThemeMode.light);
    await pump(tester, repository);

    await tap(tester, find.text('Appearance'));
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(find.byType(SimpleDialog), findsNothing);
    expect(find.text('Light'), findsOneWidget);
    expect(repository.stored, ThemeMode.light);
  });

  testWidgets('says when the choice cannot be saved', (tester) async {
    await pump(tester, FakeAppearanceRepository(failSave: true));

    await tap(tester, find.text('Appearance'));
    await tap(tester, option('Dark'));

    expect(find.text('Dark'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('screen readers get the row and which option is chosen', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, FakeAppearanceRepository(stored: ThemeMode.dark));

    expect(
      tester.getSemantics(find.byType(AppearanceTile)),
      isSemantics(
        label: 'Appearance\nDark',
        isButton: true,
        hasTapAction: true,
      ),
    );

    await tap(tester, find.text('Appearance'));
    for (final (label, checked) in [
      ('System', false),
      ('Light', false),
      ('Dark', true),
    ]) {
      expect(
        tester.getSemantics(option(label)),
        isSemantics(
          label: label,
          isChecked: checked,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
    }
    semantics.dispose();
  });

  testWidgets('is localized in Italian', (tester) async {
    await pump(
      tester,
      FakeAppearanceRepository(),
      locale: const Locale('it'),
    );

    await tap(tester, find.text('Aspetto'));

    expect(option('Sistema'), findsOneWidget);
    expect(option('Chiaro'), findsOneWidget);
    expect(option('Scuro'), findsOneWidget);
  });
}
