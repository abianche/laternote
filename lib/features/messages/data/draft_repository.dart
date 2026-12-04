import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'draft_repository.g.dart';

/// An unsealed message as stored on the device. [deliverAt] is device-local.
typedef StoredDraft = ({String body, DateTime? deliverAt, String? place});

/// Keeps the one unsealed draft in the platform's encrypted storage
/// (Keychain on iOS, never backed up or moved to another device), and its
/// image as a file in the app's cache directory, which isn't backed up
/// either and may be emptied by the OS. Sealing goes through
/// `MessagesRepository`.
class DraftRepository {
  DraftRepository(this._storage, this._cacheDirectory);

  static const _key = 'compose_draft';
  static const _imageFile = 'draft_image';

  final FlutterSecureStorage _storage;
  final Future<Directory> Function() _cacheDirectory;

  /// The draft, or null. A draft that can't be read is deleted rather than
  /// shown.
  Future<StoredDraft?> load() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null) return null;
      final json = jsonDecode(raw) as Map<String, Object?>;
      final deliverAt = json['deliver_at'] as String?;
      return (
        body: json['body'] as String,
        deliverAt: deliverAt == null ? null : DateTime.parse(deliverAt),
        place: json['place'] as String?,
      );
    } on Object {
      // Includes storage that can no longer be decrypted (e.g. the Android
      // screen lock was reset). Best effort: the next save overwrites it.
      await clear().catchError((Object _) {});
      return null;
    }
  }

  Future<void> save(StoredDraft draft) => _storage.write(
    key: _key,
    value: jsonEncode({
      'body': draft.body,
      'deliver_at': draft.deliverAt?.toIso8601String(),
      'place': draft.place,
    }),
  );

  /// Deletes the draft and its image.
  Future<void> clear() async {
    await _storage.delete(key: _key);
    await saveImage(null);
  }

  /// The draft's image, or null when there is none or it can't be read
  /// (e.g. the OS emptied the cache).
  Future<Uint8List?> loadImage() async {
    try {
      final file = await _image();
      return await file.exists() ? await file.readAsBytes() : null;
    } on Exception {
      return null;
    }
  }

  /// Saves [image] as the draft's image, or deletes it when null.
  Future<void> saveImage(Uint8List? image) async {
    final file = await _image();
    if (image != null) {
      await file.writeAsBytes(image, flush: true);
    } else if (await file.exists()) {
      await file.delete();
    }
  }

  Future<File> _image() async =>
      File('${(await _cacheDirectory()).path}/$_imageFile');
}

@Riverpod(keepAlive: true)
DraftRepository draftRepository(Ref ref) => DraftRepository(
  const FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  ),
  getApplicationCacheDirectory,
);
