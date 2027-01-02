import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/ui/sew_to_seal.dart';
import '../../../core/ui/stitches.dart';
import '../../../core/ui/knit.dart';
import '../../../l10n/app_localizations.dart';

/// The needle that seals, in a panel for [Scaffold.bottomNavigationBar], with
/// what sealing means or, when something failed, the reason.
///
/// It sits above the keyboard and, while that is open, is only the strip and
/// the [error], so there is room for the field being typed in. On a screen too
/// short for both, such as a phone in split screen, the keyboard covers it.
class SealPanel extends StatelessWidget {
  const SealPanel({
    super.key,
    required this.label,
    required this.sealingLabel,
    required this.hint,
    required this.error,
    required this.onSewn,
    required this.onSealed,
  });

  /// The needle's name, to screen readers.
  final String label;
  final String sealingLabel;

  /// What sealing means.
  final String hint;

  /// Takes the place of [hint] when not null.
  final String? error;

  /// See [SewToSeal.onSewn].
  final Future<bool> Function()? onSewn;
  final VoidCallback onSealed;

  /// With less height than this above the keyboard, the app bar and the strip
  /// would hide the field being typed in.
  static const _shortHeight = 280.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final typing = keyboard > 0;
    final covered = typing && media.size.height - keyboard < _shortHeight;
    final error = this.error;
    final text = error ?? (typing ? null : hint);
    return Padding(
      padding: EdgeInsets.only(bottom: covered ? 0 : keyboard),
      child: CustomPaint(
        // Goes on behind the round corners.
        painter: WeavePainter(Knit.of(context).weave),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: scheme.surface,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: scheme.outlineVariant, width: 1.5),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            // Android's gesture area can be taller than its bar. The keyboard
            // covers it.
            minimum: EdgeInsets.only(
              bottom: typing ? 0 : media.systemGestureInsets.bottom,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: typing ? 6 : 12,
              ),
              // Larger text would leave no room for the letter.
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 2,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SewToSeal(
                      label: label,
                      instruction: typing
                          ? null
                          : AppLocalizations.of(context).sewToSeal,
                      sealingLabel: sealingLabel,
                      onSewn: onSewn,
                      onSealed: onSealed,
                    ),
                    if (text != null)
                      // Large text scrolls here, so the strip stays put.
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: max(
                            40,
                            (media.size.height - keyboard) / 5,
                          ),
                        ),
                        child: SingleChildScrollView(
                          // Starts at the top of a new text.
                          key: ValueKey(text),
                          primary: false,
                          padding: const EdgeInsets.only(top: 10),
                          child: Semantics(
                            liveRegion: error != null,
                            child: Text(
                              text,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: error == null
                                    ? scheme.onSurfaceVariant
                                    : scheme.error,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
