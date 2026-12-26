import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../features/app_lock/application/app_lock.dart';
import '../features/messages/application/guest_mode.dart';
import '../features/messages/application/receive_letter.dart';
import '../features/messages/data/opened_files_repository.dart';
import 'router.dart';
import 'routes.dart';

part 'letter_file_routing.g.dart';

/// Receives letter files opened with the app, the one that launched it and
/// any opened while it runs, and shows each letter that is added where it
/// now is: Sealed, or the Inbox if it is already ready. While the app is
/// locked letters are still added, so a second file doesn't replace the
/// first, but shown only after the unlock, and likewise while guests
/// have the phone.
@Riverpod(keepAlive: true)
void letterFileRouting(Ref ref) {
  final files = ref.watch(openedFilesRepositoryProvider);
  final receive = ref.read(receiveLetterProvider.notifier);

  ref.listen(receiveLetterProvider, (previous, next) async {
    if (!(previous?.isLoading ?? false)) return;
    if (next case AsyncData(value: LetterReceived(added: true, :final ready))) {
      await ref.read(appLockProvider.notifier).whenOpen();
      if (!ref.mounted) return;
      await ref.read(guestModeProvider.notifier).whenOver();
      if (!ref.mounted) return;
      ref.read(routerProvider).go(ready ? Routes.home : Routes.sealed);
    }
  });

  final opened = files.opened.listen((_) => receive.receiveOpened());
  ref.onDispose(opened.cancel);
  unawaited(receive.receiveOpened());
}
