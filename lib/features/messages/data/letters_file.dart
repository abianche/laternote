import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;

import '../../../core/app_error.dart';
import '../../../core/database.dart';
import '../../../core/letter_id.dart';
import '../../../core/limits.dart';

const _format = 'laternote-letters';
const _version = 5;

/// Files from before received letters; their letters are the user's own.
const _versionWithoutSender = 4;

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
        'letters': [for (final l in letters) _letterJson(l)],
      }),
    );

Map<String, Object?> _letterJson(LetterRow l) => {
  'id': l.id,
  'body': l.body,
  'scheduledFor': _time(l.scheduledFor),
  'timezone': l.timezone,
  'createdAt': _time(l.createdAt),
  'openedAt': l.openedAt == null ? null : _time(l.openedAt!),
  'image': l.image == null ? null : base64Encode(l.image!),
  'place': l.place,
  'audio': l.audio == null ? null : base64Encode(l.audio!),
  'sender': l.sender,
};

/// Reads an export file of this version, of version 4, whose letters are all
/// the user's own, of version 3, whose letters have no audio either, of
/// version 2, whose letters have no place either, or of version 1, whose
/// letters have no image either. Anything else, including one invalid letter
/// or a repeated ID, rejects the whole file with an [InvalidFileError].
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
          withSender: version > _versionWithoutSender,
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
  required bool withSender,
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
      sender: withSender ? _sender(item) : null,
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
String? _place(Object? item) => _text(item, 'place', maxPlaceLength);

/// A letter's `sender`, trimmed: null, or text that isn't blank, of at most
/// [maxSenderLength] characters.
String? _sender(Object? item) => _text(item, 'sender', maxSenderLength);

/// A letter's [field], trimmed: null, or text that isn't blank, of at most
/// [maxLength] characters.
String? _text(Object? item, String field, int maxLength) {
  if (item is! Map<String, Object?> || !item.containsKey(field)) {
    throw const InvalidFileError();
  }
  switch (item[field]) {
    case null:
      return null;
    case final String text:
      final trimmed = text.trim();
      if (trimmed.isEmpty || trimmed.runes.length > maxLength) {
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

const _giftFormat = 'laternote-letter';
const _giftVersion = 1;

/// Largest letter file, compressed or not. Room for a letter of the longest
/// text with the largest image and voice message in base64; it also keeps a
/// wrong pick or a crafted file from filling memory.
const maxGiftBytes = 12 * 1024 * 1024;

/// Extension of a letter file.
const giftExtension = 'laternote';

/// A letter file's name: [label] with characters file systems refuse
/// replaced, and the letter file extension.
String giftFileName(String label) =>
    '${label.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '-')}.$giftExtension';

/// Writes sealed letter [letter] as a letter file given by [sender]: gzip of
/// UTF-8 JSON with the letter's fields as in an export, not yet opened. The
/// compression keeps previews and text editors from showing the text at a
/// glance; it is not encryption.
Uint8List encodeGift(LetterRow letter, String sender) => Uint8List.fromList(
  gzip.encode(
    utf8.encode(
      jsonEncode({
        'format': _giftFormat,
        'version': _giftVersion,
        'letter': _letterJson(
          letter.copyWith(
            openedAt: const Value(null),
            sender: Value(sender),
          ),
        ),
      }),
    ),
  ),
);

/// Reads a letter file as a received letter: one that has a sender and was
/// never opened. Anything else, or a file over [maxGiftBytes] compressed or
/// not, throws an [InvalidLetterFileError].
LetterRow decodeGift(Uint8List bytes) {
  if (bytes.length > maxGiftBytes) throw const InvalidLetterFileError();
  final Object? json;
  try {
    json = jsonDecode(utf8.decode(_gunzip(bytes)));
  } on FormatException {
    throw const InvalidLetterFileError();
  }
  if (json case {
    'format': _giftFormat,
    'version': _giftVersion,
    'letter': final Object? item,
  }) {
    final LetterRow letter;
    try {
      letter = _letter(
        item,
        withImage: true,
        withPlace: true,
        withAudio: true,
        withSender: true,
      );
    } on InvalidFileError {
      throw const InvalidLetterFileError();
    }
    if (letter.sender == null || letter.openedAt != null) {
      throw const InvalidLetterFileError();
    }
    return letter;
  }
  throw const InvalidLetterFileError();
}

/// [bytes] decompressed, stopping as soon as they pass [maxGiftBytes].
/// Throws a [FormatException] when they aren't gzip.
List<int> _gunzip(Uint8List bytes) {
  final out = _CappedSink(maxGiftBytes);
  gzip.decoder.startChunkedConversion(out)
    ..add(bytes)
    ..close();
  return out.bytes.takeBytes();
}

/// Collects bytes, and throws an [InvalidLetterFileError] past [max].
class _CappedSink implements Sink<List<int>> {
  _CappedSink(this.max);

  final int max;
  final bytes = BytesBuilder(copy: false);

  @override
  void add(List<int> chunk) {
    if (bytes.length + chunk.length > max) throw const InvalidLetterFileError();
    bytes.add(chunk);
  }

  @override
  void close() {}
}
