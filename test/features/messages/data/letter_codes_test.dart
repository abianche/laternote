import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/core.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/core/limits.dart';
import 'package:laternote/features/messages/data/letter_codes.dart';
import 'package:laternote/features/messages/data/letters_file.dart';

void main() {
  final random = Random(1);

  /// Text that barely compresses, so a long one takes many codes.
  String noise(int length) => String.fromCharCodes([
    for (var i = 0; i < length; i++) 0x4e00 + random.nextInt(0x5000),
  ]);

  Uint8List gift(String body, {String sender = 'Alessio'}) => encodeGift(
    LetterRow(
      id: '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e',
      body: body,
      scheduledFor: DateTime.utc(2031),
      timezone: 'Europe/Rome',
      createdAt: DateTime.utc(2029),
      place: 'Turin',
    ),
    sender,
  );

  test('a short letter takes one code', () {
    final file = gift('For you');
    final codes = splitIntoCodes(file);
    final parts = LetterCodeParts();

    expect(codes, hasLength(1));
    expect(parts.gift, isNull);
    expect(parts.add(codes.single), isTrue);
    expect(parts.gift, file);
  });

  test('codes are read in any order and more than once', () {
    final file = gift(noise(1500));
    final codes = splitIntoCodes(file);
    expect(codes.length, greaterThan(5));
    final parts = LetterCodeParts();

    final shuffled = [...codes]..shuffle(random);
    for (final code in shuffled.skip(1)) {
      expect(parts.add(code), isTrue);
      expect(parts.add(code), isTrue);
    }
    expect(parts.found, codes.length - 1);
    expect(parts.total, codes.length);
    expect(parts.gift, isNull);

    parts.add(shuffled.first);
    expect(parts.gift, file);
  });

  test('the longest text survives', () {
    final body = noise(maxMessageLength);
    final parts = LetterCodeParts();

    splitIntoCodes(gift(body)).forEach(parts.add);

    final letter = decodeGift(parts.gift!);
    expect(letter.body, body);
    expect(letter.sender, 'Alessio');
    expect(letter.place, 'Turin');
  });

  test('a code of another letter starts over with that letter', () {
    final text = noise(1500);
    final first = splitIntoCodes(gift(text));
    // The same letter from another name is another file.
    final other = gift(text, sender: 'Alessia');
    final second = splitIntoCodes(other);
    final parts = LetterCodeParts();

    first.skip(1).forEach(parts.add);
    expect(parts.add(second.first), isTrue);
    expect(parts.found, 1);

    second.forEach(parts.add);
    expect(parts.gift, other);
  });

  test('refuses other codes and keeps what it has', () {
    final codes = splitIntoCodes(gift(noise(1500)));
    final parts = LetterCodeParts()..add(codes.first);

    Uint8List changed(int at, int value) =>
        Uint8List.fromList(codes[1])..[at] = value;
    for (final code in [
      utf8.encode('https://example.com/a/long/enough/address'),
      Uint8List(0),
      // Only the header.
      Uint8List.sublistView(codes[1], 0, 16),
      // Another version.
      changed(3, 0x39),
      // An index past the count.
      changed(12, 0xff),
      // More codes than the largest file needs.
      changed(14, 0xff),
    ]) {
      expect(parts.add(code), isFalse);
    }
    expect(parts.found, 1);
    expect(parts.total, codes.length);
  });

  test('a QR code gives back the exact bytes', () async {
    final codes = splitIntoCodes(gift(noise(400)));
    const writer = BarcodeWriter(
      BarcodeFormat.qrCode,
      errorCorrection: ErrorCorrection.low,
    );
    const reader = BarcodeReader(formats: {BarcodeFormat.qrCode});

    for (final code in codes) {
      final symbol = await writer.encodeBytes(code);
      final image = await symbol.toImage(size: 400);
      final read = await reader.readPixels(
        PixelBuffer(
          image.pixels,
          width: image.width,
          height: image.height,
        ),
      );
      expect(read?.bytes, code);
    }
  });
}
