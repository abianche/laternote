import 'dart:typed_data';
import 'dart:ui';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../../../core/database.dart';
import '../../../core/limits.dart';
import '../data/giver_name_repository.dart';
import '../data/letter_codes.dart';
import '../data/letter_file_repository.dart';
import '../data/letters_file.dart';
import '../data/messages_repository.dart';

part 'give_letter.g.dart';

/// Why [sender] can't be the name a letter is given from, or null if it
/// can. Lengths count code points, as the database check does.
ValidationProblem? validateSender(String sender) {
  final trimmed = sender.trim();
  if (trimmed.isEmpty) return ValidationProblem.senderEmpty;
  if (trimmed.runes.length > maxSenderLength) {
    return ValidationProblem.senderTooLong;
  }
  return null;
}

/// The name the user last gave a letter from, to suggest it again; null
/// when there is none or it can't be read.
@riverpod
Future<String?> giverName(Ref ref) async {
  try {
    return await ref.read(giverNameRepositoryProvider).load();
  } on AppError {
    return null;
  }
}

/// Why sealed letter [id] can't be given as QR codes, or null if it can. When
/// it can't be looked up this is null, and giving it says why.
@riverpod
Future<ValidationProblem?> codeProblem(Ref ref, String id) async {
  try {
    return await ref.read(messagesRepositoryProvider).hasAttachment(id)
        ? ValidationProblem.attachmentInCode
        : null;
  } on AppError {
    return null;
  }
}

/// A letter that was handed to the share sheet, or turned into QR codes.
final class LetterGiven {
  const LetterGiven(this.id);

  final String id;
}

/// Gives one of the user's own sealed letters to someone, as a letter file
/// through the share sheet or as QR codes to scan from the screen. Holds the
/// last letter given, or null.
@riverpod
class GiveLetter extends _$GiveLetter {
  @override
  FutureOr<LetterGiven?> build() => null;

  /// Shares sealed letter [id] as given by [sender], in a file named
  /// [fileLabel] with [text] alongside, both built from the trimmed
  /// sender. [origin] anchors the share sheet on iPad. A letter that is
  /// ready or was received is refused. Returns whether the share sheet was
  /// opened; the error is in the state otherwise.
  Future<bool> give(
    String id,
    String sender, {
    required String Function(String sender) fileLabel,
    required String Function(String sender) text,
    Rect? origin,
  }) async {
    final shared = await _give(id, sender, (letter, from) async {
      await ref
          .read(letterFileRepositoryProvider)
          .share(
            encodeGift(letter, from),
            giftFileName(fileLabel(from)),
            LetterFileType.letter,
            origin,
            text: text(from),
          );
      return true;
    });
    return shared ?? false;
  }

  /// The QR codes that hold sealed letter [id] as given by [sender]. Refuses
  /// what [give] does, and a letter with an image or voice message, which
  /// would take thousands of codes. Returns null when it fails; the error is
  /// in the state.
  Future<List<Uint8List>?> codes(String id, String sender) =>
      _give(id, sender, (letter, from) async {
        if (letter.image != null || letter.audio != null) {
          throw const ValidationError(ValidationProblem.attachmentInCode);
        }
        return splitIntoCodes(encodeGift(letter, from));
      });

  /// Checks [sender] and letter [id], remembers the name and hands both to
  /// [action]. Returns its result, or null when busy or failed.
  Future<T?> _give<T>(
    String id,
    String sender,
    Future<T> Function(LetterRow letter, String from) action,
  ) async {
    if (state.isLoading) return null;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      if (validateSender(sender) case final problem?) {
        throw ValidationError(problem);
      }
      final from = sender.trim();
      final letter = await ref.read(messagesRepositoryProvider).getToGive(id);
      if (letter == null) {
        throw const ValidationError(ValidationProblem.alreadyOpening);
      }
      try {
        await ref.read(giverNameRepositoryProvider).save(from);
      } on AppError {
        // Only a suggestion for next time.
      }
      return action(letter, from);
    });
    if (ref.mounted) state = result.whenData((_) => LetterGiven(id));
    return result.value;
  }
}
