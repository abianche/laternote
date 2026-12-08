import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/settings/application/appearance.dart';
import 'package:laternote/features/settings/data/appearance_repository.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../fake_appearance_repository.dart';

void main() {
  ProviderContainer container(AppearanceRepository repository) =>
      ProviderContainer.test(
        overrides: [appearanceRepositoryProvider.overrideWithValue(repository)],
      );

  test('reads the saved choice', () async {
    final c = container(FakeAppearanceRepository(stored: ThemeMode.dark));

    expect(await c.read(appearanceProvider.future), ThemeMode.dark);
  });

  test('a failed read counts as system', () async {
    final c = container(
      FakeAppearanceRepository(stored: ThemeMode.dark, failRead: true),
    );

    expect(await c.read(appearanceProvider.future), ThemeMode.system);
  });

  test('an unknown stored value counts as system', () async {
    FlutterSecureStorage.setMockInitialValues({'appearance': 'sepia'});
    final c = container(AppearanceRepository(const FlutterSecureStorage()));

    expect(await c.read(appearanceProvider.future), ThemeMode.system);
  });

  test('choosing updates the state and saves', () async {
    final repository = FakeAppearanceRepository();
    final c = container(repository);
    await c.read(appearanceProvider.future);

    await c.read(appearanceProvider.notifier).choose(ThemeMode.light);

    expect(c.read(appearanceProvider).value, ThemeMode.light);
    expect(repository.stored, ThemeMode.light);
  });

  test('a choice that cannot be saved still applies, and throws', () async {
    final c = container(FakeAppearanceRepository(failSave: true));
    await c.read(appearanceProvider.future);

    await expectLater(
      c.read(appearanceProvider.notifier).choose(ThemeMode.dark),
      throwsA(isA<UnexpectedError>()),
    );

    expect(c.read(appearanceProvider).value, ThemeMode.dark);
  });
}
