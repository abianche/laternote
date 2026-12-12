import 'package:flutter/services.dart';
import 'package:laternote/features/backup/data/backup_folder_api.g.dart';

/// In-memory native side: [files] maps each folder handle to its files.
/// [toPick] is what the picker returns (null for a cancel). [failWrite]
/// makes the next write store half the bytes and then fail with that code;
/// [failReplace] makes renames fail. [freshAccess] is returned by the next
/// write, as when a bookmark went stale.
class FakeBackupFolderHost extends BackupFolderHostApi {
  final files = <String, Map<String, Uint8List>>{};
  final released = <String>[];
  PickedFolder? toPick;
  String? failWrite;
  String? failReplace;
  String? failPick;
  String? freshAccess;

  Map<String, Uint8List> folder(String access) =>
      files.putIfAbsent(access, () => {});

  @override
  Future<PickedFolder?> pickFolder() async {
    if (failPick case final code?) throw PlatformException(code: code);
    return toPick;
  }

  @override
  Future<void> releaseFolder(String access) async => released.add(access);

  @override
  Future<String?> writeFile(String access, String name, Uint8List bytes) async {
    if (failWrite case final code?) {
      failWrite = null;
      folder(access)[name] = bytes.sublist(0, bytes.length ~/ 2);
      throw PlatformException(code: code);
    }
    final fresh = freshAccess;
    freshAccess = null;
    if (fresh != null) files[fresh] = files.remove(access) ?? {};
    folder(fresh ?? access)[name] = bytes;
    return fresh;
  }

  @override
  Future<void> replaceFile(String access, String from, String to) async {
    if (failReplace case final code?) throw PlatformException(code: code);
    final files = folder(access);
    final bytes = files.remove(from);
    if (bytes == null) throw PlatformException(code: 'write_failed');
    files[to] = bytes;
  }

  @override
  Future<void> deleteFile(String access, String name) async =>
      folder(access).remove(name);
}
