import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/settings/data/appearance_repository.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

void main() {
  AppearanceRepository repository() =>
      AppearanceRepository(const FlutterSecureStorage());

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('is system before a choice is made', () async {
    expect(await repository().load(), ThemeMode.system);
  });

  for (final mode in ThemeMode.values) {
    test('remembers ${mode.name}', () async {
      await repository().save(mode);

      expect(await repository().load(), mode);
    });
  }

  test('an unknown stored value is an app error', () async {
    FlutterSecureStorage.setMockInitialValues({'appearance': 'sepia'});

    await expectLater(repository().load(), throwsA(isA<UnexpectedError>()));
  });

  test('storage failures become app errors', () async {
    final broken = AppearanceRepository(_BrokenStorage());

    await expectLater(broken.load(), throwsA(isA<UnexpectedError>()));
    await expectLater(
      broken.save(ThemeMode.dark),
      throwsA(isA<UnexpectedError>()),
    );
  });
}

/// Storage where every call fails.
class _BrokenStorage implements FlutterSecureStorage {
  @override
  Future<String?> read({
    required String key,
    Object? iOptions,
    Object? aOptions,
    Object? lOptions,
    Object? webOptions,
    Object? mOptions,
    Object? wOptions,
  }) => Future.error(Exception('unavailable'));

  @override
  Future<void> write({
    required String key,
    required String? value,
    Object? iOptions,
    Object? aOptions,
    Object? lOptions,
    Object? webOptions,
    Object? mOptions,
    Object? wOptions,
  }) => Future.error(Exception('unavailable'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
