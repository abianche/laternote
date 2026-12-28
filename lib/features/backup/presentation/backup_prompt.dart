import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../application/backup.dart';
import '../data/backup_folder_repository.dart';
import 'backup_outcome.dart';

/// Call after a letter is sealed: offers to choose a backup folder when it
/// is time to ask (see [BackupOffer]), and reports how choosing it went.
Future<void> offerBackup(BuildContext context, WidgetRef ref) async {
  // Keeps the provider, and so the outcome, until everything is answered.
  final outcome = ref.listenManual(backupProvider, (_, _) {});
  try {
    final backup = ref.read(backupProvider.notifier);
    final offer = await backup.letterSealed();
    if (offer == null || !context.mounted) return;
    if (!await _ask(context, offer)) return;
    await backup.chooseFolder();
    if (!context.mounted) return;
    final picked = outcome.read();
    await showBackupOutcome(context, ref, picked);
    if (picked.value is! BackupFound || !context.mounted) return;
    // What the answer about the folder's own backup led to.
    await showBackupOutcome(context, ref, outcome.read());
  } finally {
    outcome.close();
  }
}

Future<bool> _ask(BuildContext context, BackupOffer offer) async {
  final l10n = AppLocalizations.of(context);
  final choose = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      // Large text on a small screen doesn't fit otherwise.
      scrollable: true,
      icon: const Icon(Icons.folder_outlined),
      title: Text(l10n.backupPromptTitle),
      content: Text(
        // Only iOS has the letters in the device's own backup.
        defaultTargetPlatform == TargetPlatform.android
            ? l10n.backupPromptBodyAndroid
            : l10n.backupPromptBody,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(switch (offer) {
            BackupOffer.first => l10n.backupPromptLater,
            BackupOffer.last => l10n.backupPromptNotNow,
          }),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.backupChooseFolder),
        ),
      ],
    ),
  );
  return choose ?? false;
}
