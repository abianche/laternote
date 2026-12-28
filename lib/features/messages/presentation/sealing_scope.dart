import 'package:material_ui/material_ui.dart';

/// Turns [child] off while a letter or capsule is [sealing]: no taps, no
/// typing, and no going back, since leaving mid-save would look like a bug.
class SealingScope extends StatelessWidget {
  const SealingScope({super.key, required this.sealing, required this.child});

  final bool sealing;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !sealing,
    child: ExcludeFocus(
      excluding: sealing,
      child: IgnorePointer(ignoring: sealing, child: child),
    ),
  );
}
