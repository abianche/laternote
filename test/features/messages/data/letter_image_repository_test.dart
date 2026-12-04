import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/limits.dart';
import 'package:laternote/features/messages/data/letter_image_repository.dart';

/// A 1×1 PNG.
final png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakePicker picker;
  LetterImageRepository repository() => LetterImageRepository(picker);

  setUp(() => picker = _FakePicker());

  test('returns the picked photo, scaled down without metadata', () async {
    picker.result = XFile.fromData(png);

    expect(await repository().pick(), png);
    expect(picker.source, ImageSource.gallery);
    expect(picker.maxWidth, maxImageSide);
    expect(picker.maxHeight, maxImageSide);
    expect(picker.requestFullMetadata, isFalse);
  });

  test('returns null when the user cancels', () async {
    expect(await repository().pick(), isNull);
  });

  for (final (name, bytes) in [
    ('empty', Uint8List(0)),
    ('not an image', Uint8List.fromList(utf8.encode('hello'))),
    ('over the size limit', Uint8List(maxImageBytes + 1)),
  ]) {
    test('an image that is $name is rejected', () async {
      picker.result = XFile.fromData(bytes);

      await expectLater(repository().pick(), throwsA(isA<ImageError>()));
    });
  }

  test('a plugin failure maps to UnexpectedError', () async {
    picker.error = PlatformException(code: 'photo_access_denied');

    await expectLater(repository().pick(), throwsA(isA<UnexpectedError>()));
  });
}

class _FakePicker implements ImagePicker {
  XFile? result;
  Exception? error;
  ImageSource? source;
  double? maxWidth;
  double? maxHeight;
  bool? requestFullMetadata;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    this.source = source;
    this.maxWidth = maxWidth;
    this.maxHeight = maxHeight;
    this.requestFullMetadata = requestFullMetadata;
    if (error case final error?) throw error;
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
