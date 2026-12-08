import 'dart:typed_data';

import 'package:laternote/features/messages/data/draft_repository.dart';

/// In-memory [DraftRepository] holding a single [stored] draft and its
/// [image] and [audio]. Saving the draft, its image or its audio, or clearing
/// throws [saveError] / [imageError] / [audioError] / [clearError] when set.
class FakeDraftRepository implements DraftRepository {
  StoredDraft? stored;
  Uint8List? image;
  Uint8List? audio;
  int saves = 0;
  int imageSaves = 0;
  int clears = 0;
  Object? saveError;
  Object? imageError;
  Object? audioError;
  Object? clearError;

  @override
  Future<StoredDraft?> load() async => stored;

  @override
  Future<void> save(StoredDraft draft) async {
    saves++;
    if (saveError case final error?) throw error;
    stored = draft;
  }

  @override
  Future<Uint8List?> loadImage() async => image;

  @override
  Future<void> saveImage(Uint8List? image) async {
    imageSaves++;
    if (imageError case final error?) throw error;
    this.image = image;
  }

  @override
  Future<Uint8List?> loadAudio() async => audio;

  @override
  Future<void> saveAudio(Uint8List? audio) async {
    if (audioError case final error?) throw error;
    this.audio = audio;
  }

  @override
  Future<void> clear() async {
    clears++;
    if (clearError case final error?) throw error;
    stored = null;
    image = null;
    audio = null;
  }
}
