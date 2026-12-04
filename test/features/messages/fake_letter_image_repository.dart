import 'dart:async';
import 'dart:typed_data';

import 'package:laternote/features/messages/data/letter_image_repository.dart';

/// [LetterImageRepository] that returns [picked] (null: cancelled) or
/// throws [error] when set. Waits for [gate] when set.
class FakeLetterImageRepository implements LetterImageRepository {
  Uint8List? picked;
  Object? error;
  Completer<void>? gate;
  int picks = 0;

  @override
  Future<Uint8List?> pick() async {
    picks++;
    await gate?.future;
    if (error case final error?) throw error;
    return picked;
  }
}
