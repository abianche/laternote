import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/clock.dart';
import '../data/messages_repository.dart';
import '../data/scheduled_message.dart';
import 'inbox.dart';

part 'upcoming_messages.g.dart';

/// Sealed letters not ready yet, soonest first. Invalidate after
/// creating or deleting a message.
///
/// When the next letter's time comes, and whenever the app resumes, this and
/// the inbox are read again, so ready letters move there by themselves.
@riverpod
Future<List<ScheduledMessage>> upcomingMessages(Ref ref) async {
  void refresh() {
    ref
      ..invalidate(availableMessagesProvider)
      ..invalidateSelf();
  }

  // The timer below may stand still while the device sleeps.
  final lifecycle = AppLifecycleListener(onResume: refresh);
  ref.onDispose(lifecycle.dispose);

  // Taken before reading, so a letter that becomes ready meanwhile still
  // counts as next.
  final now = ref.watch(clockProvider)();
  final letters = await ref.watch(messagesRepositoryProvider).listUpcoming();
  if (!ref.mounted) return letters;
  final next = letters
      .map((m) => m.scheduledFor)
      .nonNulls
      .where((at) => at.isAfter(now))
      .firstOrNull;
  if (next != null) {
    final timer = Timer(next.difference(now), refresh);
    ref.onDispose(timer.cancel);
  }
  return letters;
}
