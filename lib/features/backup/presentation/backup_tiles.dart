import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_error.dart';
import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
import '../application/automatic_backup.dart';
import '../application/backup.dart';
import '../data/backup_folder_repository.dart';

/// Settings rows to choose, change or turn off the backup folder, and to
/// back up to it. Reports a finished backup and failures.
class BackupTiles extends ConsumerWidget {
  const BackupTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final busy = ref.watch(backupProvider).isLoading;
    final folder = ref.watch(backupFolderProvider);
    final status = ref.watch(automaticBackupProvider).value;
    ref.listen(backupProvider, (previous, next) {
      if (!(previous?.isLoading ?? false) || next.isLoading) return;
      if (next case AsyncData(value: final BackupFound found)) {
        unawaited(_askAboutFound(context, ref, found));
        return;
      }
      final text = switch (next) {
        AsyncData(value: BackedUp()) => l10n.backupDone,
        AsyncData(value: BackupLettersAdded(:final added)) => l10n.importAdded(
          added,
        ),
        AsyncData() => null,
        _ => errorMessage(context, next),
      };
      if (text == null) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    });

    final chosen = folder.value;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: const Icon(Icons.folder_outlined),
          title: Text(l10n.settingsBackupFolder),
          subtitle: switch (folder) {
            AsyncData(value: final BackupFolder f) => _FolderStatus(f, status),
            AsyncData() => Text(l10n.settingsBackupFolderOff),
            AsyncError() => Text(errorMessage(context, folder)!),
            _ => null,
          },
          enabled: !busy && folder.hasValue,
          onTap: () => chosen == null
              ? _chooseFirst(context, ref)
              : _manage(context, ref, chosen, status?.problem),
        ),
        if (chosen != null)
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: Text(l10n.settingsBackUpNow),
            subtitle: Text(
              l10n.settingsBackUpNowSubtitle(
                BackupFolderRepository.fileName,
                chosen.name,
              ),
            ),
            enabled: !busy,
            onTap: () => ref.read(backupProvider.notifier).backUpNow(),
          ),
      ],
    );
  }

  /// Warns that the file isn't encrypted before the first folder is picked.
  Future<void> _chooseFirst(BuildContext context, WidgetRef ref) async {
    final backup = ref.read(backupProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.backupWarningTitle),
        content: Text(l10n.backupWarningBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.backupChooseFolder),
          ),
        ],
      ),
    );
    if (ok ?? false) await backup.chooseFolder();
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

  Future<void> _manage(
    BuildContext context,
    WidgetRef ref,
    BackupFolder folder,
    BackupProblem? problem,
  ) async {
    final backup = ref.read(backupProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final action = await showDialog<_FolderAction>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.settingsBackupFolder),
        content: Text(
          problem == null
              ? l10n.backupFolderBody(
                  BackupFolderRepository.fileName,
                  folder.name,
                )
              : appErrorText(l10n, BackupError(problem)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _FolderAction.turnOff),
            child: Text(l10n.backupTurnOff),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _FolderAction.change),
            child: Text(
              problem == null
                  ? l10n.backupChangeFolder
                  : l10n.backupChooseAgain,
            ),
          ),
        ],
      ),
    );
    switch (action) {
      case _FolderAction.change:
        await backup.chooseFolder();
      case _FolderAction.turnOff:
        await backup.turnOff();
      case null:
        break;
    }
  }
}

enum _FolderAction { change, turnOff }

/// Where letters are backed up, or why that isn't working, and when a
/// backup last succeeded.
class _FolderStatus extends StatelessWidget {
  const _FolderStatus(this.folder, this.status);

  final BackupFolder folder;
  final BackupStatus? status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final problem = status?.problem;
    final lastSuccess = status?.lastSuccess;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (problem == null)
          Text(l10n.settingsBackupFolderOn(folder.name))
        else
          Text(
            l10n.settingsBackupFailed(
              folder.name,
              appErrorText(l10n, BackupError(problem)),
            ),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (lastSuccess != null)
          Text(l10n.settingsBackupLast(_when(context, lastSuccess.toLocal()))),
      ],
    );
  }

  static String _when(BuildContext context, DateTime at) {
    final material = MaterialLocalizations.of(context);
    return AppLocalizations.of(context).deliveryDateTime(
      material.formatMediumDate(at),
      material.formatTimeOfDay(
        TimeOfDay.fromDateTime(at),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      ),
    );
  }
}
