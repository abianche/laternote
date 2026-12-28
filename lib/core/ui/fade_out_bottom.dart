import 'package:material_ui/material_ui.dart';

/// Fades the last [height] of [child] away instead of cutting it in a hard
/// line. A list in it ends with [listPadding], so its last row can be scrolled
/// clear, and anything scrolled into view goes [height] further.
class FadeOutBottom extends StatelessWidget {
  const FadeOutBottom({super.key, required this.child});

  final Widget child;

  static const height = 24.0;
  static const listPadding = height + 8;

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    // Only the opacity counts.
    shaderCallback: (bounds) =>
        const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Colors.transparent],
        ).createShader(
          Rect.fromLTRB(0, bounds.height - height, bounds.width, bounds.height),
        ),
    child: child,
  );
}
