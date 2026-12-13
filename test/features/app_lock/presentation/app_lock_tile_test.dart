import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/localization.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/app_lock/data/app_lock_repository.dart';
import 'package:laternote/features/app_lock/presentation/app_lock_tile.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_app_lock_repository.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    FakeAppLockRepository repository, {
    Locale locale = const Locale('en'),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appLockRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: appTheme,
          locale: locale,
          supportedLocales: appSupportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const Scaffold(body: AppLockTile()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  SwitchListTile tile(WidgetTester tester) =>
      tester.widget(find.byType(SwitchListTile));

  Future<void> tap(WidgetTester tester) async {
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
  }

  testWidgets('is off by default and turns on and off with an unlock', (
    tester,
  ) async {
    final repository = FakeAppLockRepository();
    await pump(tester, repository);
    expect(tile(tester).value, isFalse);

    await tap(tester);
    expect(tile(tester).value, isTrue);

    await tap(tester);
    expect(tile(tester).value, isFalse);
    expect(repository.prompts, [
      "Confirm it's you to turn on App lock",
      "Confirm it's you to turn off App lock",
    ]);
  });

  testWidgets('a cancelled unlock changes nothing', (tester) async {
    await pump(
      tester,
      FakeAppLockRepository()..result = UnlockResult.cancelled,
    );

    await tap(tester);

    expect(tile(tester).value, isFalse);
    expect(tile(tester).onChanged, isNotNull);
  });

  testWidgets('a failed unlock says so', (tester) async {
    await pump(tester, FakeAppLockRepository()..error = const UnlockError());

    await tap(tester);

    expect(tile(tester).value, isFalse);
    expect(find.text("Couldn't unlock. Please try again."), findsOneWidget);
  });

  testWidgets('without a device lock it explains why and cannot be turned on, '
      'until one is set', (tester) async {
    final repository = FakeAppLockRepository(deviceLock: false);
    await pump(tester, repository);

    expect(find.textContaining('first set a passcode'), findsOneWidget);
    expect(tile(tester).onChanged, isNull);

    repository.deviceLock = true;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();

    expect(find.textContaining('first set a passcode'), findsNothing);
    expect(tile(tester).onChanged, isNotNull);
  });

  testWidgets('is translated', (tester) async {
    await pump(tester, FakeAppLockRepository(), locale: const Locale('it'));

    expect(find.text("Blocco dell'app"), findsOneWidget);
  });
}
