import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
import '../application/backup.dart';

/// Tells the user how a finished run of [Backup] went: a snack bar for what
/// was done or why it failed, or a question about a backup already in the
/// picked folder, which starts another run.
Future<void> showBackupOutcome(
  BuildContext context,
  WidgetRef ref,
  AsyncValue<BackupOutcome?> outcome,
) async {
  if (outcome case AsyncData(value: final BackupFound found)) {
    await _askAboutFound(context, ref, found);
    return;
  }
  final l10n = AppLocalizations.of(context);
  final text = switch (outcome) {
    AsyncData(value: BackedUp()) => l10n.backupDone,
    AsyncData(value: BackupLettersAdded(:final added)) => l10n.importAdded(
      added,
    ),
    AsyncData() => null,
    _ => errorMessage(context, outcome),
  };
  if (text == null) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Asks what to do with a backup that using the picked folder would
/// replace.
Future<void> _askAboutFound(
  BuildContext context,
  WidgetRef ref,
  BackupFound found,
) async {
  final backup = ref.read(backupProvider.notifier);
  final l10n = AppLocalizations.of(context);
  final letters = found.letters;
  final addLetters = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.backupFoundTitle),
      content: Text(
        letters == null
            ? l10n.backupFoundUnreadable(found.folder.name)
            : l10n.backupFoundBody(letters.length, found.folder.name),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.backupFoundReplace),
        ),
        if (letters != null)
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.backupFoundAdd),
          ),
      ],
    ),
  );
  if (addLetters == null) {
    await backup.giveUp(found);
  } else {
    await backup.useFolder(found, addLetters: addLetters);
  }
}
