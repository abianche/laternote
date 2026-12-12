import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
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
    ref.listen(backupProvider, (previous, next) {
      if (!(previous?.isLoading ?? false) || next.isLoading) return;
      final text = switch (next) {
        AsyncData(value: BackedUp()) => l10n.backupDone,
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
            AsyncData(value: final BackupFolder f) => Text(
              l10n.settingsBackupFolderOn(f.name),
            ),
            AsyncData() => Text(l10n.settingsBackupFolderOff),
            AsyncError() => Text(errorMessage(context, folder)!),
            _ => null,
          },
          enabled: !busy && folder.hasValue,
          onTap: () => chosen == null
              ? _chooseFirst(context, ref)
              : _manage(context, ref, chosen),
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

  Future<void> _manage(
    BuildContext context,
    WidgetRef ref,
    BackupFolder folder,
  ) async {
    final backup = ref.read(backupProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final action = await showDialog<_FolderAction>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.settingsBackupFolder),
        content: Text(
          l10n.backupFolderBody(BackupFolderRepository.fileName, folder.name),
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
            child: Text(l10n.backupChangeFolder),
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
