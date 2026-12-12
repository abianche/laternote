import 'dart:convert';
import 'dart:typed_data';

import 'letters_file.dart';

/// Letter file bytes in one QR code. Small enough for a code that a phone
/// camera reads easily from another phone's screen.
const maxCodeData = 400;

/// Starts every code, so other QR codes are told apart. Ends with the
/// version of the layout below.
final _magic = ascii.encode('LTN1');

/// The letter's mark: the last bytes of its file, which are gzip's checksum
/// and length of the content. It differs between letters and stays the same
/// when one is shown again.
const _markLength = 8;

/// Magic, mark, index and count (two bytes each, big-endian).
final _headerLength = _magic.length + _markLength + 4;

/// Splits letter file [gift] into the content of one or more QR codes, to be
/// read back in any order by [LetterCodeParts]. [gift] has no image or voice
/// message, so it is small.
List<Uint8List> splitIntoCodes(Uint8List gift) {
  final count = (gift.length / maxCodeData).ceil();
  final mark = Uint8List.sublistView(gift, gift.length - _markLength);
  return [
    for (var i = 0; i < count; i++)
      (BytesBuilder()
            ..add(_magic)
            ..add(mark)
            ..add([i >> 8, i & 0xff, count >> 8, count & 0xff])
            ..add(
              Uint8List.sublistView(
                gift,
                i * maxCodeData,
                i == count - 1 ? gift.length : (i + 1) * maxCodeData,
              ),
            ))
          .toBytes(),
  ];
}

/// Puts a letter file back together from scanned QR codes. Codes come in any
/// order and more than once; one of another letter starts over with that
/// letter, so two are never mixed.
class LetterCodeParts {
  final _parts = <int, Uint8List>{};
  String? _letter;
  int _total = 0;

  /// How many of the letter's codes were read.
  int get found => _parts.length;

  /// How many codes the letter has; 0 before the first one.
  int get total => _total;

  /// Adds scanned [code]. Returns false, changing nothing, when it isn't
  /// part of a letter.
  bool add(Uint8List code) {
    if (code.length <= _headerLength) return false;
    for (final (i, byte) in _magic.indexed) {
      if (code[i] != byte) return false;
    }
    final numbers = ByteData.sublistView(code, _headerLength - 4);
    final index = numbers.getUint16(0);
    final count = numbers.getUint16(2);
    if (index >= count || count > maxGiftBytes ~/ maxCodeData) return false;

    final letter = '$count ${code.sublist(_magic.length, _headerLength - 4)}';
    if (letter != _letter) {
      _letter = letter;
      _total = count;
      _parts.clear();
    }
    _parts[index] = code.sublist(_headerLength);
    return true;
  }

  /// The letter file once every code was read, null before. It is checked
  /// when it is decoded, like any letter file.
  Uint8List? get gift {
    if (_total == 0 || found < _total) return null;
    final bytes = BytesBuilder(copy: false);
    for (var i = 0; i < _total; i++) {
      bytes.add(_parts[i]!);
    }
    return bytes.takeBytes();
  }
}
