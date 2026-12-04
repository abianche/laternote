import 'dart:convert';
import 'dart:typed_data';

import '../../../core/app_error.dart';
import '../../../core/database.dart';
import '../../../core/limits.dart';

const _format = 'laternote-letters';
const _version = 2;

/// Files from before images; their letters are read with no image.
const _versionWithoutImages = 1;

/// Writes [letters] as an export file (UTF-8 JSON, all times in UTC, images
/// in base64).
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
            },
        ],
      }),
    );

/// Reads an export file of this version or of version 1, whose letters have
/// no image. Anything else, including one invalid letter or a repeated ID,
/// rejects the whole file with an [InvalidFileError].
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
      when version == _version || version == _versionWithoutImages) {
    final letters = [
      for (final item in items) _letter(item, withImage: version == _version),
    ];
    if ({for (final l in letters) l.id}.length != letters.length) {
      throw const InvalidFileError();
    }
    return letters;
  }
  throw const InvalidFileError();
}

LetterRow _letter(Object? item, {required bool withImage}) => switch (item) {
  {
    'id': final String id,
    'body': final String body,
    'scheduledFor': final String scheduledFor,
    'timezone': final String timezone,
    'createdAt': final String createdAt,
    'openedAt': final String? openedAt,
  }
      when id.isNotEmpty &&
          timezone.isNotEmpty &&
          body.isNotEmpty &&
          body.length <= maxMessageLength =>
    LetterRow(
      id: id,
      body: body,
      scheduledFor: _parse(scheduledFor),
      timezone: timezone,
      createdAt: _parse(createdAt),
      openedAt: openedAt == null ? null : _parse(openedAt),
      image: withImage ? _image(item) : null,
    ),
  _ => throw const InvalidFileError(),
};

/// A letter's `image`: null, or base64 of at most [maxImageBytes].
Uint8List? _image(Object? item) {
  switch (item) {
    case {'image': null}:
      return null;
    case {'image': final String data}:
      final Uint8List bytes;
      try {
        bytes = base64Decode(data);
      } on FormatException {
        throw const InvalidFileError();
      }
      if (bytes.isEmpty || bytes.length > maxImageBytes) {
        throw const InvalidFileError();
      }
      return bytes;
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
