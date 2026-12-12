import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/clock.dart';
import '../../messages/data/letters_file.dart';
import '../../messages/data/messages_repository.dart';
import '../data/backup_folder_repository.dart';

part 'backup.g.dart';

/// The chosen backup folder, or null when backup is off.
@riverpod
Future<BackupFolder?> backupFolder(Ref ref) =>
    ref.watch(backupFolderRepositoryProvider).load();

/// The backup was written.
final class BackedUp {
  const BackedUp();
}

/// Chooses, changes or turns off the backup folder and backs up to it.
/// Holds the outcome of the last run: [BackedUp], or null when there is
/// nothing to report.
@riverpod
class Backup extends _$Backup {
  @override
  FutureOr<BackedUp?> build() => null;

  /// Lets the user pick the backup folder, replacing any earlier one.
  Future<void> chooseFolder() => _run(() async {
    final picked = await ref.read(backupFolderRepositoryProvider).pick();
    if (picked != null && ref.mounted) ref.invalidate(backupFolderProvider);
    return null;
  });

  /// Forgets the backup folder.
  Future<void> turnOff() => _run(() async {
    await ref.read(backupFolderRepositoryProvider).turnOff();
    if (ref.mounted) ref.invalidate(backupFolderProvider);
    return null;
  });

  /// Writes every letter, in the export format, to the backup file in the
  /// chosen folder, replacing the earlier backup.
  Future<void> backUpNow() => _run(() async {
    final repository = ref.read(backupFolderRepositoryProvider);
    final folder = await repository.load();
    if (folder == null) return null;
    final now = ref.read(clockProvider)();
    final letters = await ref.read(messagesRepositoryProvider).exportAll();
    await repository.write(folder, encodeLetters(letters, now));
    return const BackedUp();
  });

  Future<void> _run(Future<BackedUp?> Function() action) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(action);
    if (ref.mounted) state = result;
  }
}
