import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';

part 'giver_name_repository.g.dart';

/// Remembers on this device the name the user last gave a letter from.
class GiverNameRepository {
  GiverNameRepository(this._storage);

  static const _key = 'giver_name';

  final FlutterSecureStorage _storage;

  /// The last name used, or null before the first letter is given.
  Future<String?> load() async {
    try {
      return await _storage.read(key: _key);
    } on Object {
      throw const UnexpectedError();
    }
  }

  Future<void> save(String name) async {
    try {
      await _storage.write(key: _key, value: name);
    } on Object {
      throw const UnexpectedError();
    }
  }
}

@Riverpod(keepAlive: true)
GiverNameRepository giverNameRepository(Ref ref) => GiverNameRepository(
  const FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  ),
);
