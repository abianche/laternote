import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';

part 'tutorial_repository.g.dart';

/// Remembers on this device that the first-launch tutorial was skipped or
/// finished.
class TutorialRepository {
  TutorialRepository(this._storage);

  static const _key = 'tutorial_seen';

  final FlutterSecureStorage _storage;

  Future<bool> isSeen() async {
    try {
      return await _storage.read(key: _key) != null;
    } on Object {
      throw const UnexpectedError();
    }
  }

  Future<void> markSeen() async {
    try {
      await _storage.write(key: _key, value: 'true');
    } on Object {
      throw const UnexpectedError();
    }
  }
}

@Riverpod(keepAlive: true)
TutorialRepository tutorialRepository(Ref ref) => TutorialRepository(
  const FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  ),
);
