import 'dart:async';
import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/clock.dart';
import '../../backup/application/automatic_backup.dart';
import '../../notifications/application/ready_notifications.dart';
import '../data/letter_file_repository.dart';
import '../data/letters_file.dart';
import '../data/messages_repository.dart';
import '../data/opened_files_repository.dart';
import 'inbox.dart';
import 'upcoming_messages.dart';

part 'receive_letter.g.dart';

/// A letter file that was read: who gave it, when it opens (device-local,
/// or null when the user chooses) and whether it was added, or was already
/// on the device.
final class LetterReceived {
  const LetterReceived({
    required this.sender,
    required this.scheduledFor,
    required this.ready,
    required this.added,
  });

  final String sender;
  final DateTime? scheduledFor;

  /// Already past its time, so it is in the Inbox rather than Sealed.
  final bool ready;
  final bool added;

  @override
  bool operator ==(Object other) =>
      other is LetterReceived &&
      other.sender == sender &&
      other.scheduledFor == scheduledFor &&
      other.ready == ready &&
      other.added == added;

  @override
  int get hashCode => Object.hash(sender, scheduledFor, ready, added);
}

/// Adds letters given by someone else, from a file opened with the app or
/// picked in it, or from scanned QR codes. Holds the outcome of the last one, or null when there is
/// nothing to report (no file, or the pick was cancelled). Files are read
/// one at a time.
@Riverpod(keepAlive: true)
class ReceiveLetter extends _$ReceiveLetter {
  Future<void> _queue = Future.value();

  @override
  FutureOr<LetterReceived?> build() => null;

  /// Receives the file last opened with the app, if any.
  Future<void> receiveOpened() =>
      _enqueue(() => ref.read(openedFilesRepositoryProvider).take());

  /// Lets the user pick a letter file and receives it.
  Future<void> pick() =>
      _enqueue(() => ref.read(letterFileRepositoryProvider).pickLetter());

  /// Receives letter file [gift], read from QR codes.
  Future<void> receiveScanned(Uint8List gift) => _enqueue(() async => gift);

  Future<void> _enqueue(Future<Uint8List?> Function() read) =>
      _queue = _queue.then((_) => _receive(read));

  Future<void> _receive(Future<Uint8List?> Function() read) async {
    if (!ref.mounted) return;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      final bytes = await read();
      if (bytes == null) return null;
      final letter = decodeGift(bytes);
      final added =
          await ref.read(messagesRepositoryProvider).importLetters([letter]) >
          0;
      if (added && ref.mounted) {
        ref
          ..invalidate(upcomingMessagesProvider)
          ..invalidate(availableMessagesProvider);
        ref.read(automaticBackupProvider.notifier).lettersChanged();
        unawaited(ref.read(readyNotificationsProvider.notifier).sync());
      }
      return LetterReceived(
        sender: letter.sender!,
        scheduledFor: letter.scheduledFor?.toLocal(),
        ready: switch (letter.scheduledFor) {
          null => false,
          final at => !at.isAfter(ref.read(clockProvider)()),
        },
        added: added,
      );
    });
    if (ref.mounted) state = result;
  }
}
