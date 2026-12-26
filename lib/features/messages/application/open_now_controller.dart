import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../backup/application/automatic_backup.dart';
import '../data/messages_repository.dart';
import 'inbox.dart';
import 'upcoming_messages.dart';

part 'open_now_controller.g.dart';

/// A letter, or a whole capsule, that was just opened.
typedef OpenedNow = ({String id, bool isCapsule});

/// Opens a sealed letter, or a capsule, that opens when the user chooses:
/// makes it ready now and refreshes both lists. Holds the last one opened,
/// for the caller to show it.
@riverpod
class OpenNowController extends _$OpenNowController {
  @override
  FutureOr<OpenedNow?> build() => null;

  Future<void> open(String id) => _open((id: id, isCapsule: false));

  Future<void> openCapsule(String id) => _open((id: id, isCapsule: true));

  Future<void> _open(OpenedNow opened) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final backup = ref.read(automaticBackupProvider.notifier);
    final result = await AsyncValue.guard(() async {
      final repository = ref.read(messagesRepositoryProvider);
      await (opened.isCapsule
          ? repository.openCapsuleNow(opened.id)
          : repository.openNow(opened.id));
      return opened;
    });
    if (result.hasValue) backup.lettersChanged();
    if (!ref.mounted) return;
    ref
      ..invalidate(upcomingMessagesProvider)
      ..invalidate(availableMessagesProvider);
    state = result;
  }
}
