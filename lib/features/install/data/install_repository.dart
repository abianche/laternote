import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';

part 'install_repository.g.dart';

/// Tells a fresh install apart from a later launch. On iOS the Keychain
/// survives uninstalling the app while its files don't, so a reinstall would
/// otherwise inherit the old draft and flags.
class InstallRepository {
  InstallRepository(this._storage, this._supportDirectory);

  static const _markerFile = 'installed';

  /// Where versions up to 1.5.0 kept which Inbox groups were open. It can
  /// name places of letters deleted since.
  static const _openGroupsKey = 'inbox_expanded';

  final FlutterSecureStorage _storage;
  final Future<Directory> Function() _supportDirectory;

  /// On a fresh install, clears the app's secure storage and writes the
  /// marker; otherwise deletes only the Inbox's old list of open groups.
  Future<void> prepare() async {
    try {
      final directory = await _supportDirectory();
      final marker = File('${directory.path}/$_markerFile');
      if (await marker.exists()) {
        await _storage.delete(key: _openGroupsKey);
        return;
      }
      await _storage.deleteAll();
      await directory.create(recursive: true);
      await marker.writeAsString('');
    } on Object {
      throw const UnexpectedError();
    }
  }
}

@Riverpod(keepAlive: true)
InstallRepository installRepository(Ref ref) => InstallRepository(
  const FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  ),
  getApplicationSupportDirectory,
);
