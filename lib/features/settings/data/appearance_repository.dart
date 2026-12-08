import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';

part 'appearance_repository.g.dart';

/// Remembers on this device whether the app is light, dark or follows the
/// system.
class AppearanceRepository {
  AppearanceRepository(this._storage);

  static const _key = 'appearance';

  final FlutterSecureStorage _storage;

  /// The saved choice, or [ThemeMode.system] if none was made.
  Future<ThemeMode> load() async {
    try {
      final name = await _storage.read(key: _key);
      return name == null ? ThemeMode.system : ThemeMode.values.byName(name);
    } on Object {
      throw const UnexpectedError();
    }
  }

  Future<void> save(ThemeMode mode) async {
    try {
      await _storage.write(key: _key, value: mode.name);
    } on Object {
      throw const UnexpectedError();
    }
  }
}

@Riverpod(keepAlive: true)
AppearanceRepository appearanceRepository(Ref ref) => AppearanceRepository(
  const FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  ),
);
