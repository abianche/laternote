import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/settings/data/appearance_repository.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

/// In-memory [AppearanceRepository]. [stored] is what survives a restart;
/// [failRead] and [failSave] make storage fail.
class FakeAppearanceRepository implements AppearanceRepository {
  FakeAppearanceRepository({
    this.stored = ThemeMode.system,
    this.failRead = false,
    this.failSave = false,
  });

  ThemeMode stored;
  final bool failRead;
  final bool failSave;

  @override
  Future<ThemeMode> load() async {
    if (failRead) throw const UnexpectedError();
    return stored;
  }

  @override
  Future<void> save(ThemeMode mode) async {
    if (failSave) throw const UnexpectedError();
    stored = mode;
  }
}
