import 'dart:typed_data';

import 'package:laternote/core/database.dart';
import 'package:laternote/features/backup/application/automatic_backup.dart';
import 'package:laternote/features/messages/data/letters_file.dart';

/// Encodes in place: isolates never finish in widget tests.
class FakeBackupEncoder implements BackupEncoder {
  const FakeBackupEncoder();

  @override
  Future<Uint8List> encode(List<LetterRow> letters, DateTime now) async =>
      encodeLetters(letters, now);
}
