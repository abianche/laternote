import 'package:material_ui/material_ui.dart';

import '../../../core/ui/knit.dart';
import '../../../core/ui/stitches.dart';
import '../../../l10n/app_localizations.dart';

/// A blank page that starts a new letter: compose's first words handwritten on
/// its first line, and a pencil at the line's end. The rest of it is empty, to
/// be tucked behind the pockets.
///
/// To screen readers it is one button, "New message".
class NewLetterPage extends StatelessWidget {
  const NewLetterPage({super.key, required this.onTap, this.flat = false});

  final VoidCallback onTap;

  /// Lower, for a short screen.
  final bool flat;

  static double _top(bool flat) => flat ? 7 : 11;

  /// The line's height. It grows with the user's text size up to a point; past
  /// it the words shrink to fit.
  static double _line(BuildContext context, bool flat) =>
      (flat ? 32 : 40) *
      (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(1, 1.4);

  /// The part of the page that must stay in sight.
  static double headHeightOf(BuildContext context, {required bool flat}) =>
      _top(flat) + _line(context, flat) + (flat ? 3 : 8);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final knit = Knit.of(context);
    final scheme = Theme.of(context).colorScheme;
    final pencil = flat ? 30.0 : 38.0;
    final shape = StitchedBorder(
      side: BorderSide(color: knit.outline, width: 1.5),
      radius: 16,
      stitch: knit.stitchCalm,
    );
    return Semantics(
      container: true,
      button: true,
      label: l10n.homeNewMessage,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: knit.fabric,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.fromLTRB(18, _top(flat), 14, 0),
              child: SizedBox(
                height: _line(context, flat),
                child: Row(
                  spacing: 10,
                  children: [
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: knit.rule, width: 1.5),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.bottomLeft,
                            child: Text(
                              l10n.composeBodyHint,
                              style: knit.letter.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: SizedBox.square(
                        dimension: pencil,
                        child: Icon(
                          Icons.edit_outlined,
                          size: pencil * 0.55,
                          color: scheme.onPrimary,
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
