import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'letter_voice_repository.dart';

part 'draft_repository.g.dart';

/// An unsealed message as stored on the device. [deliverAt] is device-local.
typedef StoredDraft = ({
  String body,
  DateTime? deliverAt,
  bool opensWhenChosen,
  String openWhen,
  String? place,
});

/// Keeps the one unsealed draft in the platform's encrypted storage
/// (Keychain on iOS, never backed up or moved to another device), and its
/// image and voice message as files in the app's cache directory, which isn't
/// backed up either and may be emptied by the OS. Sealing goes through
/// `MessagesRepository`.
class DraftRepository {
  DraftRepository(this._storage, this._cacheDirectory);

  static const _key = 'compose_draft';
  static const _imageFile = 'draft_image';
  static const _audioFile = 'draft_audio';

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
        // Absent in a draft saved before letters could open when chosen.
        opensWhenChosen: json['opens_when_chosen'] as bool? ?? false,
        openWhen: json['open_when'] as String? ?? '',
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
      'opens_when_chosen': draft.opensWhenChosen,
      'open_when': draft.openWhen,
      'place': draft.place,
    }),
  );

  /// Deletes the draft, its image and its voice message, with anything
  /// recording or playing one left behind.
  Future<void> clear() async {
    await _storage.delete(key: _key);
    await saveImage(null);
    await saveAudio(null);
    final voice = voiceDirectory(await _cacheDirectory());
    if (await voice.exists()) await voice.delete(recursive: true);
  }

  /// The draft's image, or null when there is none or it can't be read
  /// (e.g. the OS emptied the cache).
  Future<Uint8List?> loadImage() => _load(_imageFile);

  /// Saves [image] as the draft's image, or deletes it when null.
  Future<void> saveImage(Uint8List? image) => _saveFile(_imageFile, image);

  /// The draft's voice message, or null like [loadImage].
  Future<Uint8List?> loadAudio() => _load(_audioFile);

  /// Saves [audio] as the draft's voice message, or deletes it when null.
  Future<void> saveAudio(Uint8List? audio) => _saveFile(_audioFile, audio);

  Future<Uint8List?> _load(String name) async {
    try {
      final file = await _file(name);
      return await file.exists() ? await file.readAsBytes() : null;
    } on Exception {
      return null;
    }
  }

  Future<void> _saveFile(String name, Uint8List? bytes) async {
    final file = await _file(name);
    if (bytes != null) {
      await file.writeAsBytes(bytes, flush: true);
    } else if (await file.exists()) {
      await file.delete();
    }
  }

  Future<File> _file(String name) async =>
      File('${(await _cacheDirectory()).path}/$name');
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
