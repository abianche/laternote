import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/new_message_hint.dart';

/// Shows [child] and dismisses home's New message arrow for good once it
/// appears, whichever way it was reached.
class DismissesNewMessageHint extends ConsumerStatefulWidget {
  const DismissesNewMessageHint({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<DismissesNewMessageHint> createState() =>
      _DismissesNewMessageHintState();
}

class _DismissesNewMessageHintState
    extends ConsumerState<DismissesNewMessageHint> {
  @override
  void initState() {
    super.initState();
    final hint = ref.read(newMessageHintDismissedProvider.notifier);
    // Providers can't change while the tree builds.
    unawaited(Future.microtask(hint.dismiss));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
