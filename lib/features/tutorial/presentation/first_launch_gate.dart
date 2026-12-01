import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/stitches.dart';
import '../application/tutorial_seen.dart';
import 'tutorial_screen.dart';

/// Shows the tutorial in place of [child] until it has been skipped or
/// finished once.
class FirstLaunchGate extends ConsumerWidget {
  const FirstLaunchGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(tutorialSeenProvider)) {
        AsyncData(value: false) => TutorialScreen(
          onDone: () => ref.read(tutorialSeenProvider.notifier).markSeen(),
        ),
        AsyncData() || AsyncError() => child,
        // Reading the flag takes a moment: no spinner, just the wool.
        _ => const Scaffold(body: Woven(child: SizedBox.expand())),
      };
}
