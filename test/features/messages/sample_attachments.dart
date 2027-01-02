import 'dart:io';

import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/data/sample_attachments_repository.dart';

/// The real sample files, read from the repo because only development builds
/// bundle them.
final SampleAttachments sampleAttachments = (
  image: File('assets/samples/photo.jpg').readAsBytesSync(),
  audio: File('assets/samples/voice.m4a').readAsBytesSync(),
);

/// Returns [sampleAttachments], or fails when [failing].
class FakeSampleAttachmentsRepository implements SampleAttachmentsRepository {
  bool failing = false;

  @override
  Future<SampleAttachments> load() async =>
      failing ? throw const UnexpectedError() : sampleAttachments;
}
