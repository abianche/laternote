import 'dart:typed_data';

import 'package:laternote/features/messages/data/draft_repository.dart';

/// In-memory [DraftRepository] holding a single [stored] draft and its
/// [image]. Saving the draft, saving its image or clearing throws
/// [saveError] / [imageError] / [clearError] when set.
class FakeDraftRepository implements DraftRepository {
  StoredDraft? stored;
  Uint8List? image;
  int saves = 0;
  int imageSaves = 0;
  int clears = 0;
  Object? saveError;
  Object? imageError;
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
  Future<void> clear() async {
    clears++;
    if (clearError case final error?) throw error;
    stored = null;
    image = null;
  }
}
