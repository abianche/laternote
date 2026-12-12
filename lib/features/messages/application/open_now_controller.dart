import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../backup/application/automatic_backup.dart';
import '../data/messages_repository.dart';
import 'inbox.dart';
import 'upcoming_messages.dart';

part 'open_now_controller.g.dart';

/// Opens a sealed letter that opens when the user chooses: makes it ready
/// now and refreshes both lists. Holds the ID of the last letter opened, for
/// the caller to show it.
@riverpod
class OpenNowController extends _$OpenNowController {
  @override
  FutureOr<String?> build() => null;

  Future<void> open(String id) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final backup = ref.read(automaticBackupProvider.notifier);
    final result = await AsyncValue.guard(() async {
      await ref.read(messagesRepositoryProvider).openNow(id);
      return id;
    });
    if (result.hasValue) backup.lettersChanged();
    if (!ref.mounted) return;
    ref
      ..invalidate(upcomingMessagesProvider)
      ..invalidate(availableMessagesProvider);
    state = result;
  }
}
