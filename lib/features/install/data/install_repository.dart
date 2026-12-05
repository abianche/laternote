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

  final FlutterSecureStorage _storage;
  final Future<Directory> Function() _supportDirectory;

  /// On a fresh install, clears the app's secure storage and writes the
  /// marker; otherwise does nothing.
  Future<void> prepare() async {
    try {
      final directory = await _supportDirectory();
      final marker = File('${directory.path}/$_markerFile');
      if (await marker.exists()) return;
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
