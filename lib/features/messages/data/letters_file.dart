import 'dart:convert';
import 'dart:typed_data';

import '../../../core/app_error.dart';
import '../../../core/database.dart';
import '../../../core/letter_id.dart';
import '../../../core/limits.dart';

const _format = 'laternote-letters';
const _version = 4;

/// Files from before voice messages; their letters are read with no audio.
const _versionWithoutAudio = 3;

/// Files from before places; their letters are read with no place or
/// audio.
const _versionWithoutPlaces = 2;

/// Files from before images; their letters are read with no image,
/// place or audio.
const _versionWithoutImages = 1;

/// Writes [letters] as an export file (UTF-8 JSON, all times in UTC, images
/// and audio in base64).
Uint8List encodeLetters(List<LetterRow> letters, DateTime exportedAt) =>
    utf8.encode(
      jsonEncode({
        'format': _format,
        'version': _version,
        'exportedAt': _time(exportedAt),
        'letters': [
          for (final l in letters)
            {
              'id': l.id,
              'body': l.body,
              'scheduledFor': _time(l.scheduledFor),
              'timezone': l.timezone,
              'createdAt': _time(l.createdAt),
              'openedAt': l.openedAt == null ? null : _time(l.openedAt!),
              'image': l.image == null ? null : base64Encode(l.image!),
              'place': l.place,
              'audio': l.audio == null ? null : base64Encode(l.audio!),
            },
        ],
      }),
    );

/// Reads an export file of this version, of version 3, whose letters have no
/// audio, of version 2, whose letters have no place either, or of version 1,
/// whose letters have no image either. Anything else, including one invalid
/// letter or a repeated ID, rejects the whole file with an
/// [InvalidFileError].
List<LetterRow> decodeLetters(Uint8List bytes) {
  final Object? json;
  try {
    json = jsonDecode(utf8.decode(bytes));
  } on FormatException {
    throw const InvalidFileError();
  }
  if (json
      case {
        'format': _format,
        'version': final int version,
        'letters': final List<Object?> items,
      }
      when version >= _versionWithoutImages && version <= _version) {
    final letters = [
      for (final item in items)
        _letter(
          item,
          withImage: version > _versionWithoutImages,
          withPlace: version > _versionWithoutPlaces,
          withAudio: version > _versionWithoutAudio,
        ),
    ];
    if ({for (final l in letters) l.id}.length != letters.length) {
      throw const InvalidFileError();
    }
    return letters;
  }
  throw const InvalidFileError();
}

LetterRow _letter(
  Object? item, {
  required bool withImage,
  required bool withPlace,
  required bool withAudio,
}) => switch (item) {
  {
    'id': final String id,
    'body': final String body,
    'scheduledFor': final String scheduledFor,
    'timezone': final String timezone,
    'createdAt': final String createdAt,
    'openedAt': final String? openedAt,
  }
      when isLetterId(id) &&
          timezone.isNotEmpty &&
          body.trim().isNotEmpty &&
          // Code points, as when sealing and in the database.
          body.runes.length <= maxMessageLength =>
    LetterRow(
      id: id,
      body: body,
      scheduledFor: _parse(scheduledFor),
      timezone: timezone,
      createdAt: _parse(createdAt),
      openedAt: openedAt == null ? null : _parse(openedAt),
      image: withImage ? _bytes(item, 'image', maxImageBytes) : null,
      place: withPlace ? _place(item) : null,
      audio: withAudio ? _bytes(item, 'audio', maxAudioBytes) : null,
    ),
  _ => throw const InvalidFileError(),
};

/// A letter's [field]: null, or base64 of at most [maxBytes].
Uint8List? _bytes(Object? item, String field, int maxBytes) {
  if (item is! Map<String, Object?> || !item.containsKey(field)) {
    throw const InvalidFileError();
  }
  switch (item[field]) {
    case null:
      return null;
    case final String data:
      final Uint8List bytes;
      try {
        bytes = base64Decode(data);
      } on FormatException {
        throw const InvalidFileError();
      }
      if (bytes.isEmpty || bytes.length > maxBytes) {
        throw const InvalidFileError();
      }
      return bytes;
    default:
      throw const InvalidFileError();
  }
}

/// A letter's `place`, trimmed: null, or text that isn't blank, of at most
/// [maxPlaceLength] characters.
String? _place(Object? item) {
  switch (item) {
    case {'place': null}:
      return null;
    case {'place': final String place}:
      final trimmed = place.trim();
      if (trimmed.isEmpty || trimmed.runes.length > maxPlaceLength) {
        throw const InvalidFileError();
      }
      return trimmed;
    default:
      throw const InvalidFileError();
  }
}

String _time(DateTime t) => t.toUtc().toIso8601String();

/// An ISO 8601 time with a zone (`Z` or an offset); a time without one would
/// depend on the reading device's zone.
DateTime _parse(String value) {
  final time = DateTime.tryParse(value);
  if (time == null || !time.isUtc) throw const InvalidFileError();
  return time;
}
