import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../../../core/database.dart';
import '../../messages/application/inbox.dart';
import '../../messages/application/upcoming_messages.dart';
import '../../messages/data/letters_file.dart';
import '../../messages/data/messages_repository.dart';
import '../../notifications/application/ready_notifications.dart';
import '../data/backup_folder_repository.dart';
import 'automatic_backup.dart';

part 'backup.g.dart';

/// What the last run did, for the UI to report or ask about.
sealed class BackupOutcome {
  const BackupOutcome();
}

/// The letters were backed up.
final class BackedUp extends BackupOutcome {
  const BackedUp();
}

/// The picked [folder] already has a backup that using it would replace: the
/// user decides with [Backup.useFolder] or [Backup.giveUp].
final class BackupFound extends BackupOutcome {
  const BackupFound(this.folder, this.letters);

  final BackupFolder folder;

  /// The backup's letters that aren't on this device, at least one; null
  /// when the file can't be read.
  final List<LetterRow>? letters;
}

/// The letters of a backup already in the folder were added.
final class BackupLettersAdded extends BackupOutcome {
  const BackupLettersAdded(this.added);

  final int added;
}

/// Chooses, changes or turns off the backup folder and backs up to it.
/// Holds the outcome of the last run, or null when there is nothing to
/// report.
@riverpod
class Backup extends _$Backup {
  @override
  FutureOr<BackupOutcome?> build() => null;

  /// Counts a letter the user sealed, and returns whether to offer a backup
  /// folder now. Best effort: never fails, so it can't get in the way of
  /// sealing.
  Future<BackupOffer?> letterSealed() async {
    try {
      return await ref.read(backupFolderRepositoryProvider).letterSealed();
    } on AppError {
      return null;
    }
  }

  /// Lets the user pick the backup folder, replacing any earlier one. If it
  /// holds a backup with letters that aren't on this device, nothing changes
  /// yet and the outcome is a [BackupFound].
  Future<void> chooseFolder() => _run(() async {
    final repository = ref.read(backupFolderRepositoryProvider);
    final messages = ref.read(messagesRepositoryProvider);
    final backup = ref.read(automaticBackupProvider.notifier);
    final folder = await repository.pick();
    if (folder == null) return null;
    return _orGiveUp(repository, folder, () async {
      final found = await _find(folder, repository, messages);
      if (found == null) {
        await backup.useFolder(folder);
      } else if (!ref.mounted) {
        // Nobody is left to ask.
        await repository.giveUp(folder);
      }
      return found;
    });
  });

  /// Makes the folder of [found] the backup folder, first adding its letters
  /// to this device if [addLetters]; otherwise they are lost with the next
  /// backup.
  Future<void> useFolder(BackupFound found, {required bool addLetters}) => _run(
    () => _orGiveUp(
      ref.read(backupFolderRepositoryProvider),
      found.folder,
      () async {
        final backup = ref.read(automaticBackupProvider.notifier);
        BackupOutcome? outcome;
        if (addLetters) {
          final added = await ref
              .read(messagesRepositoryProvider)
              .importLetters(found.letters!);
          outcome = BackupLettersAdded(added);
          if (ref.mounted) {
            ref
              ..invalidate(upcomingMessagesProvider)
              ..invalidate(availableMessagesProvider);
            unawaited(ref.read(readyNotificationsProvider.notifier).sync());
          }
        }
        await backup.useFolder(found.folder);
        return outcome;
      },
    ),
  );

  /// Leaves the folder of [found] and its backup alone.
  Future<void> giveUp(BackupFound found) => _run(() async {
    await ref.read(backupFolderRepositoryProvider).giveUp(found.folder);
    return null;
  });

  /// Forgets the backup folder.
  Future<void> turnOff() => _run(() async {
    await ref.read(automaticBackupProvider.notifier).turnOff();
    return null;
  });

  /// Writes every letter, in the export format, to the backup file in the
  /// chosen folder, replacing the earlier backup.
  Future<void> backUpNow() => _run(
    () async => await ref.read(automaticBackupProvider.notifier).backUpNow()
        ? const BackedUp()
        : null,
  );

  /// The backup in [folder], if replacing it would lose anything.
  Future<BackupFound?> _find(
    BackupFolder folder,
    BackupFolderRepository repository,
    MessagesRepository messages,
  ) async {
    final List<LetterRow> letters;
    try {
      final bytes = await repository.read(folder);
      if (bytes == null) return null;
      letters = decodeLetters(bytes);
    } on InvalidFileError {
      return BackupFound(folder, null);
    }
    final here = await messages.letterIds();
    final missing = [
      for (final l in letters)
        if (!here.contains(l.id)) l,
    ];
    return missing.isEmpty ? null : BackupFound(folder, missing);
  }

  /// Runs [action], giving up access to [folder] if it fails.
  Future<T> _orGiveUp<T>(
    BackupFolderRepository repository,
    BackupFolder folder,
    Future<T> Function() action,
  ) async {
    try {
      return await action();
    } on Object {
      await repository.giveUp(folder);
      rethrow;
    }
  }

  Future<void> _run(Future<BackupOutcome?> Function() action) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(action);
    if (ref.mounted) state = result;
  }
}
