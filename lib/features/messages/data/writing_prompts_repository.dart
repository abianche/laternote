import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';

part 'writing_prompts_repository.g.dart';

/// Remembers on this device whether compose offers writing prompts.
class WritingPromptsRepository {
  WritingPromptsRepository(this._storage);

  static const _key = 'writing_prompts';

  final FlutterSecureStorage _storage;

  /// Whether prompts are on; they are until turned off.
  Future<bool> load() async {
    final String? value;
    try {
      value = await _storage.read(key: _key);
    } on Object {
      throw const UnexpectedError();
    }
    return switch (value) {
      null || 'on' => true,
      'off' => false,
      _ => throw const UnexpectedError(),
    };
  }

  Future<void> save({required bool enabled}) async {
    try {
      await _storage.write(key: _key, value: enabled ? 'on' : 'off');
    } on Object {
      throw const UnexpectedError();
    }
  }
}

@Riverpod(keepAlive: true)
WritingPromptsRepository writingPromptsRepository(Ref ref) =>
    WritingPromptsRepository(
      const FlutterSecureStorage(
        iOptions: IOSOptions(
          accessibility: KeychainAccessibility.first_unlock_this_device,
        ),
      ),
    );
