import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../data/appearance_repository.dart';

part 'appearance.g.dart';

/// Whether the app is light, dark or follows the system. A choice that can't
/// be read counts as [ThemeMode.system].
@Riverpod(keepAlive: true)
class Appearance extends _$Appearance {
  @override
  Future<ThemeMode> build() async {
    try {
      return await ref.watch(appearanceRepositoryProvider).load();
    } on AppError {
      return ThemeMode.system;
    }
  }

  /// Applies [mode] at once, then saves it. If saving fails, [mode] stays
  /// until the app closes and the [AppError] is thrown.
  Future<void> choose(ThemeMode mode) async {
    state = AsyncData(mode);
    await ref.read(appearanceRepositoryProvider).save(mode);
  }
}
