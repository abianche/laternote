import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../../messages/data/letter_file_repository.dart';
import 'backup_folder_api.g.dart';

part 'backup_folder_repository.g.dart';

/// The folder backups are written to.
final class BackupFolder {
  const BackupFolder({required this.access, required this.name});

  /// Opaque handle the native side uses to reach the folder again.
  final String access;

  /// The folder's name, to show the user.
  final String name;
}

/// When sealing a letter leads to offering a backup folder: after the first
/// letter, and one last time after the fifth.
enum BackupOffer { first, last }

/// How backups to the chosen folder are going.
final class BackupStatus {
  const BackupStatus({this.lastSuccess, this.problem, this.pending = false});

  factory BackupStatus._parse(String stored) {
    final json = jsonDecode(stored) as Map<String, Object?>;
    final lastSuccess = json['lastSuccess'] as String?;
    final problem = json['problem'] as String?;
    return BackupStatus(
      lastSuccess: lastSuccess == null ? null : DateTime.parse(lastSuccess),
      problem: problem == null ? null : BackupProblem.values.byName(problem),
      pending: json['pending']! as bool,
    );
  }

  /// When a backup last succeeded (UTC), or null when none has.
  final DateTime? lastSuccess;

  /// Why the last backup failed, or null when it succeeded.
  final BackupProblem? problem;

  /// Whether letters changed since the last successful backup.
  final bool pending;

  String _encode() => jsonEncode({
    'lastSuccess': lastSuccess?.toUtc().toIso8601String(),
    'problem': problem?.name,
    'pending': pending,
  });
}

/// The only code that talks to the native backup folder API
/// (`pigeons/backup_folder.dart`) and remembers the folder, in secure
/// storage. Failures are rethrown as [AppError]s.
class BackupFolderRepository {
  BackupFolderRepository(this._host, this._storage);

  /// The backup file's name. Each backup replaces it.
  static const fileName = 'laternote-backup.json';

  /// Where a backup is written before it replaces [fileName].
  static const partName = 'laternote-backup.json.part';

  static const _accessKey = 'backup_folder_access';
  static const _nameKey = 'backup_folder_name';
  static const _statusKey = 'backup_status';

  /// How many letters were sealed while a folder may still be offered.
  static const _offerSealsKey = 'backup_offer_seals';
  static const _lastOfferSeals = 5;

  final BackupFolderHostApi _host;
  final FlutterSecureStorage _storage;

  /// The chosen folder, or null when backup is off.
  Future<BackupFolder?> load() => _stored(() async {
    final access = await _storage.read(key: _accessKey);
    final name = await _storage.read(key: _nameKey);
    if (access == null || name == null) return null;
    return BackupFolder(access: access, name: name);
  });

  /// Lets the user pick a folder, to [use] or [giveUp] next. Returns null
  /// when they cancel.
  Future<BackupFolder?> pick() async {
    final picked = await _native(_host.pickFolder);
    if (picked == null) return null;
    return BackupFolder(access: picked.access, name: picked.name);
  }

  /// Makes [folder] the backup folder, giving up access to the previous one.
  Future<void> use(BackupFolder folder) async {
    final previous = await load();
    // Someone who finds backup by themselves, or turns it off later, isn't
    // asked again.
    await _saveOfferSeals(_lastOfferSeals);
    await _save(folder);
    // Picking the same folder again gives the same handle on Android.
    if (previous != null && previous.access != folder.access) {
      await _release(previous.access);
    }
  }

  /// Gives up access to a picked [folder] that won't be used, unless it is
  /// the backup folder already.
  Future<void> giveUp(BackupFolder folder) async {
    if ((await load())?.access != folder.access) await _release(folder.access);
  }

  /// Forgets the backup folder. Files already in it stay.
  Future<void> turnOff() async {
    final folder = await load();
    await _stored(() async {
      await _storage.delete(key: _accessKey);
      await _storage.delete(key: _nameKey);
    });
    if (folder != null) await _release(folder.access);
  }

  /// Counts a sealed letter, and returns whether to offer a backup folder
  /// now. Null when one is chosen or it isn't time to ask.
  Future<BackupOffer?> letterSealed() async {
    if (await load() != null) return null;
    final earlier = await _stored(
      () async => int.parse(await _storage.read(key: _offerSealsKey) ?? '0'),
    );
    if (earlier >= _lastOfferSeals) return null;
    final seals = earlier + 1;
    await _saveOfferSeals(seals);
    return switch (seals) {
      1 => BackupOffer.first,
      _lastOfferSeals => BackupOffer.last,
      _ => null,
    };
  }

  /// How the last backups to the folder went. A stored status that can't be
  /// read throws an [UnexpectedError].
  Future<BackupStatus> loadStatus() => _stored(() async {
    final stored = await _storage.read(key: _statusKey);
    return stored == null ? const BackupStatus() : BackupStatus._parse(stored);
  });

  Future<void> saveStatus(BackupStatus status) => _stored(
    () => _storage.write(key: _statusKey, value: status._encode()),
  );

  /// The backup already in [folder], or null when there is none. One too
  /// large to import throws an [InvalidFileError].
  Future<Uint8List?> read(BackupFolder folder) =>
      _native(() => _host.readFile(folder.access, fileName, maxImportBytes));

  /// Writes [bytes] to [fileName] in [folder]. The new content goes to
  /// [partName] first and only replaces the earlier backup once it is all
  /// written, so a failed write leaves that backup as it was.
  Future<void> write(BackupFolder folder, Uint8List bytes) async {
    final String? fresh;
    try {
      fresh = await _native(
        () => _host.writeFile(folder.access, partName, bytes),
      );
    } on AppError {
      try {
        await _host.deleteFile(folder.access, partName);
      } on Exception {
        // The folder is unusable already; the partial file is harmless and
        // the next backup overwrites it.
      }
      rethrow;
    }
    final access = fresh ?? folder.access;
    if (fresh != null) {
      await _save(BackupFolder(access: fresh, name: folder.name));
    }
    // A failed replace keeps the complete new file: it may be the only copy.
    await _native(() => _host.replaceFile(access, partName, fileName));
  }

  Future<void> _save(BackupFolder folder) => _stored(() async {
    await _storage.write(key: _accessKey, value: folder.access);
    await _storage.write(key: _nameKey, value: folder.name);
  });

  Future<void> _saveOfferSeals(int seals) =>
      _stored(() => _storage.write(key: _offerSealsKey, value: '$seals'));

  Future<void> _release(String access) async {
    try {
      await _host.releaseFolder(access);
    } on Exception {
      // Nothing to undo: the folder is forgotten either way.
    }
  }

  Future<T> _native<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PlatformException catch (e) {
      if (e.code == 'too_large') throw const InvalidFileError();
      throw BackupError(switch (e.code) {
        'folder_missing' => BackupProblem.folderMissing,
        'permission_lost' => BackupProblem.permissionLost,
        'no_space' => BackupProblem.noSpace,
        'unsupported_folder' => BackupProblem.unsupportedFolder,
        _ => BackupProblem.failed,
      });
    }
  }

  Future<T> _stored<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on Object {
      throw const UnexpectedError();
    }
  }
}

@Riverpod(keepAlive: true)
BackupFolderRepository backupFolderRepository(Ref ref) =>
    BackupFolderRepository(
      BackupFolderHostApi(),
      const FlutterSecureStorage(
        iOptions: IOSOptions(
          accessibility: KeychainAccessibility.first_unlock_this_device,
        ),
      ),
    );
