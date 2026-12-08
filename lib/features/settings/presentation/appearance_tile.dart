import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_error.dart';
import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
import '../application/appearance.dart';

/// Settings row with the current appearance; tapping it offers System, Light
/// and Dark.
class AppearanceTile extends ConsumerWidget {
  const AppearanceTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final appearance = ref.watch(appearanceProvider);
    final current = appearance.value;
    return ListTile(
      leading: const Icon(Icons.brightness_6_outlined),
      title: Text(l10n.settingsAppearance),
      subtitle: Text(switch (appearance) {
        AsyncData(:final value) => _label(l10n, value),
        AsyncError() => l10n.errorUnexpected,
        _ => '…',
      }),
      onTap: current == null ? null : () => _choose(context, ref, current),
    );
  }

  Future<void> _choose(
    BuildContext context,
    WidgetRef ref,
    ThemeMode current,
  ) async {
    final appearance = ref.read(appearanceProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final chosen = await showDialog<ThemeMode>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.settingsAppearance),
        children: [
          RadioGroup<ThemeMode>(
            groupValue: current,
            onChanged: (mode) => Navigator.pop(context, mode),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final mode in ThemeMode.values)
                  RadioListTile(
                    value: mode,
                    // Tapping the current choice closes the dialog too, with
                    // null.
                    toggleable: true,
                    title: Text(_label(l10n, mode)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (chosen == null) return;
    try {
      await appearance.choose(chosen);
    } on AppError catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(appErrorText(l10n, error))));
    }
  }

  String _label(AppLocalizations l10n, ThemeMode mode) => switch (mode) {
    ThemeMode.system => l10n.appearanceSystem,
    ThemeMode.light => l10n.appearanceLight,
    ThemeMode.dark => l10n.appearanceDark,
  };
}
