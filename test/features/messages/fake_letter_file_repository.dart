import 'dart:typed_data';
import 'dart:ui';

import 'package:laternote/features/messages/data/letter_file_repository.dart';

/// In-memory [LetterFileRepository]: [shared] and [saved] hold what was
/// shared and saved, [cancelSave] cancels the save dialog, [toPick] is what
/// the picker returns (null for a cancel), [error] makes every call throw.
class FakeLetterFileRepository implements LetterFileRepository {
  final shared =
      <({Uint8List bytes, String name, LetterFileType type, String? text})>[];

  /// Where the last share sheet pointed.
  Rect? shareOrigin;
  final saved = <({Uint8List bytes, String name, LetterFileType type})>[];
  bool cancelSave = false;
  Uint8List? toPick;
  Object? error;

  @override
  Future<void> share(
    Uint8List bytes,
    String name,
    LetterFileType type,
    Rect? origin, {
    String? text,
  }) async {
    if (error case final error?) throw error;
    shareOrigin = origin;
    shared.add((bytes: bytes, name: name, type: type, text: text));
  }

  @override
  Future<bool> save(Uint8List bytes, String name, LetterFileType type) async {
    if (error case final error?) throw error;
    if (cancelSave) return false;
    saved.add((bytes: bytes, name: name, type: type));
    return true;
  }

  @override
  Future<Uint8List?> pick() async {
    if (error case final error?) throw error;
    return toPick;
  }

  /// What [pickLetter] returns (null for a cancel).
  Uint8List? letterToPick;

  @override
  Future<Uint8List?> pickLetter() async {
    if (error case final error?) throw error;
    return letterToPick;
  }
}
