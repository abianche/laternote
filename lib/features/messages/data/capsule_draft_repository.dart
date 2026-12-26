import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import 'capsule.dart';
import 'letter_opening.dart';

part 'capsule_draft_repository.g.dart';

/// A guest's finished letter, waiting for its capsule to be sealed.
/// [writtenAt] is device-local.
typedef GuestLetter = ({
  String id,
  String body,
  String sender,
  DateTime writtenAt,
});

/// The letter a guest was writing when the app went to the background.
typedef UnfinishedLetter = ({String body, String sender});

/// A capsule still collecting letters.
class CapsuleDraft {
  const CapsuleDraft({
    required this.capsule,
    required this.opening,
    this.letters = const [],
    this.unfinished,
  });

  final Capsule capsule;
  final LetterOpening opening;

  /// In the order they were written.
  final List<GuestLetter> letters;

  /// Null unless the app was closed while a guest was writing.
  final UnfinishedLetter? unfinished;
}

/// Keeps the one capsule still collecting letters in the platform's
/// encrypted storage, like the user's own draft: never backed up or moved to
/// another device. Sealing goes through `MessagesRepository`. Failures are
/// rethrown as [AppError]s; unlike the user's draft, a capsule that can't be
/// read is never deleted by itself, because it holds other people's letters.
class CapsuleDraftRepository {
  CapsuleDraftRepository(this._storage);

  static const _key = 'capsule_draft';
  static const _lettersKey = 'capsule_draft_letters';
  static const _unfinishedKey = 'capsule_draft_unfinished';

  final FlutterSecureStorage _storage;

  /// The capsule in progress, or null when there is none.
  Future<CapsuleDraft?> load() => _guard(() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    final json = jsonDecode(raw) as Map<String, Object?>;
    final deliverAt = json['deliver_at'] as String?;
    final letters =
        jsonDecode((await _storage.read(key: _lettersKey))!) as List<Object?>;
    final unfinished = await _storage.read(key: _unfinishedKey);
    return CapsuleDraft(
      capsule: (id: json['id'] as String, name: json['name'] as String),
      opening: (
        deliverAt: deliverAt == null ? null : DateTime.parse(deliverAt),
        opensWhenChosen: json['opens_when_chosen'] as bool,
        openWhen: json['open_when'] as String,
      ),
      letters: [
        for (final item in letters.cast<Map<String, Object?>>())
          (
            id: item['id'] as String,
            body: item['body'] as String,
            sender: item['sender'] as String,
            writtenAt: DateTime.parse(item['written_at'] as String).toLocal(),
          ),
      ],
      unfinished: unfinished == null ? null : _unfinished(unfinished),
    );
  });

  UnfinishedLetter _unfinished(String raw) {
    final json = jsonDecode(raw) as Map<String, Object?>;
    return (body: json['body'] as String, sender: json['sender'] as String);
  }

  /// Starts a new capsule with no letters.
  Future<void> start(Capsule capsule, LetterOpening opening) =>
      _guard(() async {
        await _storage.delete(key: _unfinishedKey);
        // Before the capsule itself, so one that exists always has its list.
        await saveLetters(const []);
        await saveDetails(capsule, opening);
      });

  Future<void> saveDetails(Capsule capsule, LetterOpening opening) => _guard(
    () => _storage.write(
      key: _key,
      value: jsonEncode({
        'id': capsule.id,
        'name': capsule.name,
        'deliver_at': opening.deliverAt?.toIso8601String(),
        'opens_when_chosen': opening.opensWhenChosen,
        'open_when': opening.openWhen,
      }),
    ),
  );

  Future<void> saveLetters(List<GuestLetter> letters) => _guard(
    () => _storage.write(
      key: _lettersKey,
      value: jsonEncode([
        for (final l in letters)
          {
            'id': l.id,
            'body': l.body,
            'sender': l.sender,
            'written_at': l.writtenAt.toUtc().toIso8601String(),
          },
      ]),
    ),
  );

  /// Saves the letter being written, or forgets it when null.
  Future<void> saveUnfinished(UnfinishedLetter? letter) => _guard(
    () => letter == null
        ? _storage.delete(key: _unfinishedKey)
        : _storage.write(
            key: _unfinishedKey,
            value: jsonEncode({'body': letter.body, 'sender': letter.sender}),
          ),
  );

  /// Deletes the capsule and its letters.
  Future<void> clear() => _guard(() async {
    await _storage.delete(key: _unfinishedKey);
    // The capsule goes first: without it, letters left behind by a failure
    // are never shown or sealed again, and the next capsule replaces them.
    await _storage.delete(key: _key);
    await _storage.delete(key: _lettersKey);
  });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on Object {
      throw const UnexpectedError();
    }
  }
}

@Riverpod(keepAlive: true)
CapsuleDraftRepository capsuleDraftRepository(Ref ref) =>
    CapsuleDraftRepository(
      const FlutterSecureStorage(
        iOptions: IOSOptions(
          accessibility: KeychainAccessibility.first_unlock_this_device,
        ),
      ),
    );
