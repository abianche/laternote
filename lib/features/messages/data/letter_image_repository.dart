import 'dart:typed_data';
import 'dart:ui';

import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../../../core/limits.dart';

part 'letter_image_repository.g.dart';

/// JPEG quality of a picked image once it is scaled down.
const _imageQuality = 85;

/// The only place that picks images from the device's photos. Plugin
/// failures are rethrown as [AppError]s.
class LetterImageRepository {
  const LetterImageRepository(this._picker);

  final ImagePicker _picker;

  /// Lets the user pick one photo and returns it scaled down to
  /// [maxImageSide], or null when they cancel. Throws an [ImageError] when it
  /// can't be decoded or is still over [maxImageBytes].
  Future<Uint8List?> pick() async {
    final XFile? file;
    final Uint8List bytes;
    try {
      file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: maxImageSide.toDouble(),
        maxHeight: maxImageSide.toDouble(),
        imageQuality: _imageQuality,
        // Skips the photo library permission on iOS; metadata isn't needed.
        requestFullMetadata: false,
      );
      if (file == null) return null;
      bytes = await file.readAsBytes();
    } on Exception {
      // PlatformException and I/O failures from the plugin.
      throw const UnexpectedError();
    }
    if (bytes.isEmpty || bytes.length > maxImageBytes) {
      throw const ImageError();
    }
    await checkDecodable(bytes);
    return bytes;
  }
}

/// Throws an [ImageError] unless Flutter can decode [bytes] as an image.
Future<void> checkDecodable(Uint8List bytes) async {
  try {
    final buffer = await ImmutableBuffer.fromUint8List(bytes);
    final descriptor = await ImageDescriptor.encoded(buffer);
    descriptor.dispose();
    buffer.dispose();
  } on Exception {
    throw const ImageError();
  }
}

@Riverpod(keepAlive: true)
LetterImageRepository letterImageRepository(Ref ref) =>
    LetterImageRepository(ImagePicker());
