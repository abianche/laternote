import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../../../core/clock.dart';
import '../../../core/database.dart';
import '../../messages/data/letters_file.dart';
import '../../messages/data/messages_repository.dart';
import '../data/backup_folder_repository.dart';

part 'automatic_backup.g.dart';

/// How long letters must stay unchanged before they are backed up, so
/// changes in quick succession lead to one write.
const backupDelay = Duration(seconds: 3);

/// The chosen backup folder, or null when backup is off.
@riverpod
Future<BackupFolder?> backupFolder(Ref ref) =>
    ref.watch(backupFolderRepositoryProvider).load();

/// Turns letters into the backup file, off the main isolate because images
/// and voice messages can make it large. Overridden in widget tests, where
/// isolates never finish.
class BackupEncoder {
  const BackupEncoder();

  Future<Uint8List> encode(List<LetterRow> letters, DateTime now) =>
      Isolate.run(() => encodeLetters(letters, now));
}

@Riverpod(keepAlive: true)
BackupEncoder backupEncoder(Ref ref) => const BackupEncoder();

/// An automatic backup that failed. Each is a new object, so one that fails
/// like the last is told again.
final class BackupFailure {
  BackupFailure(this.problem);

  final BackupProblem problem;
}

/// The last automatic backup that failed while the app runs, for the app to
/// tell the user each time.
@Riverpod(keepAlive: true)
class BackupFailureNotice extends _$BackupFailureNotice {
  @override
  BackupFailure? build() => null;

  void failed(BackupProblem problem) => state = BackupFailure(problem);
}

/// Writes the backup, by itself after letters change and when the user asks,
/// and holds how the last one went. Automatic backups are best effort: their
/// failures are recorded and told, but never get in the way of what changed
/// the letters. Changes not backed up yet are remembered and written with
/// the next backup, also after a restart.
@Riverpod(keepAlive: true)
class AutomaticBackup extends _$AutomaticBackup {
  /// Runs backups and folder changes one after another.
  Future<void> _queue = Future.value();
  Timer? _timer;

  /// Counts changes, to tell those made while a backup is being written.
  int _changes = 0;

  BackupFolderRepository get _repository =>
      ref.read(backupFolderRepositoryProvider);

  @override
  Future<BackupStatus> build() async {
    ref.onDispose(() => _timer?.cancel());
    BackupStatus status;
    try {
      status = await _repository.loadStatus();
    } on AppError {
      // Changes may be waiting, so back up; that also replaces the status.
      status = const BackupStatus(pending: true);
    }
    if (status.pending && ref.mounted) _schedule();
    return status;
  }

  /// Backs up soon, if a folder is chosen. Returns at once and never fails.
  void lettersChanged() {
    _changes++;
    unawaited(_lettersChanged());
  }

  Future<void> _lettersChanged() async {
    try {
      if (await _repository.load() == null) return;
      final status = await future;
      if (!ref.mounted) return;
      _schedule();
      if (status.pending) return;
      await _set(
        BackupStatus(
          lastSuccess: status.lastSuccess,
          problem: status.problem,
          pending: true,
        ),
      );
    } on AppError {
      // The folder can't be read now; the next change tries again.
    }
  }

  /// Writes a backup that is still waiting for [backupDelay] now, e.g. when
  /// the app goes to the background and may be killed.
  void flush() {
    if (_timer?.isActive ?? false) unawaited(_backUpQuietly());
  }

  /// Writes every letter to the backup file now, replacing the earlier
  /// backup. Returns false when no folder is chosen.
  Future<bool> backUpNow() => _enqueue(_write);

  /// Makes [folder] the backup folder and starts a first backup to it.
  Future<void> useFolder(BackupFolder folder) async {
    await _enqueue(() async {
      await _repository.use(folder);
      await _folderChanged(const BackupStatus(pending: true));
    });
    unawaited(_backUpQuietly());
  }

  /// Forgets the backup folder.
  Future<void> turnOff() => _enqueue(() async {
    await _repository.turnOff();
    await _folderChanged(const BackupStatus());
  });

  Future<void> _folderChanged(BackupStatus status) async {
    _timer?.cancel();
    await future;
    if (!ref.mounted) return;
    ref.invalidate(backupFolderProvider);
    await _set(status);
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(backupDelay, () => unawaited(_backUpQuietly()));
  }

  Future<void> _backUpQuietly() async {
    _timer?.cancel();
    try {
      await _enqueue(() async {
        if (!ref.mounted) return;
        try {
          await _write();
        } on Object {
          if (!ref.mounted) return;
          final problem = state.value?.problem;
          if (problem == null) return;
          ref.read(backupFailureNoticeProvider.notifier).failed(problem);
        }
      });
    } on Object {
      // Best effort (see class doc); the next change tries again.
    }
  }

  Future<bool> _write() async {
    final earlier = await future;
    final folder = await _repository.load();
    if (folder == null) return false;
    _timer?.cancel();
    final changes = _changes;
    final now = ref.read(clockProvider)();
    try {
      final letters = await ref.read(messagesRepositoryProvider).exportAll();
      final bytes = await ref.read(backupEncoderProvider).encode(letters, now);
      await _repository.write(folder, bytes);
    } on Object catch (e) {
      await _set(
        BackupStatus(
          lastSuccess: earlier.lastSuccess,
          problem: e is BackupError ? e.problem : BackupProblem.failed,
          pending: true,
        ),
      );
      rethrow;
    }
    await _set(BackupStatus(lastSuccess: now, pending: _changes != changes));
    return true;
  }

  /// Shows [status] and remembers it on the device.
  Future<void> _set(BackupStatus status) async {
    if (!ref.mounted) return;
    state = AsyncData(status);
    try {
      await _repository.saveStatus(status);
    } on AppError {
      // Still right until the app closes.
    }
  }

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final run = _queue.then((_) => action());
    _queue = run.then((_) {}, onError: (_) {});
    return run;
  }
}
