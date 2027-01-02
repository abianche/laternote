import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/clock.dart';
import '../../backup/application/automatic_backup.dart';
import '../../notifications/application/ready_notifications.dart';
import '../data/device_timezone.dart';
import '../data/messages_repository.dart';
import '../data/sample_attachments_repository.dart';
import '../data/sample_letters.dart';
import 'inbox.dart';
import 'upcoming_messages.dart';

part 'development_letters.g.dart';

/// What the last run did, for the UI to report.
sealed class DevelopmentLettersOutcome {
  const DevelopmentLettersOutcome(this.count);

  /// How many letters it added or deleted.
  final int count;
}

final class SamplesAdded extends DevelopmentLettersOutcome {
  const SamplesAdded(super.count);
}

final class AllLettersDeleted extends DevelopmentLettersOutcome {
  const AllLettersDeleted(super.count);
}

/// Fills a development build with sample letters and empties it again. Holds
/// the outcome of the last run. One runs at a time.
@riverpod
class DevelopmentLetters extends _$DevelopmentLetters {
  @override
  FutureOr<DevelopmentLettersOutcome?> build() => null;

  /// Adds a new set of sample letters, next to any already there.
  Future<void> addSamples() => _run(() async {
    final attachments = await ref
        .read(sampleAttachmentsRepositoryProvider)
        .load();
    final timezone = await ref.read(deviceTimezoneProvider.future);
    final added = await ref
        .read(messagesRepositoryProvider)
        .importLetters(
          sampleLetters(
            now: ref.read(clockProvider)(),
            newId: const Uuid().v4,
            timezone: timezone,
            attachments: attachments,
          ),
        );
    _lettersChanged((notifications) => notifications.sync());
    return SamplesAdded(added);
  });

  /// Deletes every letter on the device, whatever its state.
  Future<void> deleteAll() => _run(() async {
    final ids = await ref.read(messagesRepositoryProvider).deleteAll();
    if (ids.isNotEmpty) {
      _lettersChanged((notifications) => notifications.lettersDeleted(ids));
    }
    return AllLettersDeleted(ids.length);
  });

  void _lettersChanged(
    Future<void> Function(ReadyNotifications notifications) update,
  ) {
    ref.read(automaticBackupProvider.notifier).lettersChanged();
    ref
      ..invalidate(upcomingMessagesProvider)
      ..invalidate(availableMessagesProvider);
    unawaited(update(ref.read(readyNotificationsProvider.notifier)));
  }

  Future<void> _run(
    Future<DevelopmentLettersOutcome> Function() action,
  ) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    // Finish even if Settings is closed meanwhile.
    final link = ref.keepAlive();
    final result = await AsyncValue.guard(action);
    if (ref.mounted) state = result;
    link.close();
  }
}
