import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'guest_mode.g.dart';

/// Whether the phone is in guests' hands, to write letters for a capsule.
/// Until the owner ends it nothing else may be opened or told, so guests
/// don't come across the owner's letters.
@Riverpod(keepAlive: true)
class GuestMode extends _$GuestMode {
  Completer<void>? _over;

  @override
  bool build() => false;

  void enter() => state = true;

  void leave() {
    state = false;
    _over?.complete();
    _over = null;
  }

  /// Completes once the owner has the phone.
  Future<void> whenOver() async {
    while (state) {
      await (_over ??= Completer()).future;
    }
  }
}
