import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
import '../application/development_letters.dart';

/// Settings rows of development builds, to add sample letters and to delete
/// every letter.
class DevelopmentLettersTiles extends ConsumerWidget {
  const DevelopmentLettersTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final busy = ref.watch(developmentLettersProvider).isLoading;
    ref.listen(developmentLettersProvider, (previous, next) {
      if (!(previous?.isLoading ?? false) || next.isLoading) return;
      final text = switch (next) {
        AsyncData(value: SamplesAdded(:final count)) => l10n.importAdded(count),
        AsyncData(value: AllLettersDeleted(:final count)) => l10n.deleteAllDone(
          count,
        ),
        _ => errorMessage(context, next),
      };
      if (text == null) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    });

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: const Icon(Icons.library_add_outlined),
          title: Text(l10n.settingsAddSamples),
          subtitle: Text(l10n.settingsAddSamplesSubtitle),
          enabled: !busy,
          onTap: () =>
              ref.read(developmentLettersProvider.notifier).addSamples(),
        ),
        ListTile(
          leading: const Icon(Icons.delete_sweep_outlined),
          title: Text(l10n.settingsDeleteAll),
          subtitle: Text(l10n.settingsDeleteAllSubtitle),
          enabled: !busy,
          onTap: () => _confirmDeleteAll(context, ref),
        ),
      ],
    );
  }

  Future<void> _confirmDeleteAll(BuildContext context, WidgetRef ref) async {
    final letters = ref.read(developmentLettersProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteAllTitle),
        content: Text(l10n.deleteAllContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await letters.deleteAll();
  }
}
