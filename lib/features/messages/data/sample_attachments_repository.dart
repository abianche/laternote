import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';

part 'sample_attachments_repository.g.dart';

/// The image and voice message the sample letters share.
typedef SampleAttachments = ({Uint8List image, Uint8List audio});

/// Reads the sample attachments, which only development builds bundle.
class SampleAttachmentsRepository {
  SampleAttachmentsRepository(this._bundle);

  final AssetBundle _bundle;

  Future<SampleAttachments> load() async => (
    image: await _read('assets/samples/photo.jpg'),
    audio: await _read('assets/samples/voice.m4a'),
  );

  Future<Uint8List> _read(String asset) async {
    try {
      return Uint8List.sublistView(await _bundle.load(asset));
      // What a bundle throws for an asset it doesn't have.
    } on FlutterError {
      throw const UnexpectedError();
    }
  }
}

@Riverpod(keepAlive: true)
SampleAttachmentsRepository sampleAttachmentsRepository(Ref ref) =>
    SampleAttachmentsRepository(rootBundle);
