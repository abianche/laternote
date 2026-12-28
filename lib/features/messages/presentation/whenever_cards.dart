import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/ui/envelope.dart';
import '../../../core/ui/knit.dart';
import '../../../l10n/app_localizations.dart';
import '../application/capsule_bundles.dart';
import '../data/scheduled_message.dart';
import 'envelope_tile.dart';
import 'sealed_entry.dart';

/// The sealed letters that open when the user chooses, under their title: a
/// row that scrolls sideways or, if it [wraps], as many lines as they need.
class WheneverCards extends StatelessWidget {
  const WheneverCards({super.key, required this.wraps, required this.children});

  final bool wraps;

  /// Each a [WheneverCard], with a key.
  final List<Widget> children;

  static const _side = 14.0;
  static const _gap = 8.0;
  static const _shadow = 6.0;

  /// The least a card is wide, before the user's text size.
  static const _least = 136.0;

  /// How much of the first card that doesn't fit is seen, to show there are
  /// more.
  static const _cut = 0.4;

  double _cardWidth(double width, double least) {
    if (wraps) {
      final room = width - 2 * _side;
      final fit = max(1, (room + _gap) ~/ (least + _gap));
      // Rounded down, or the last on a line may not fit.
      return ((room - (fit - 1) * _gap) / fit).floorToDouble();
    }
    final room = width - _side;
    final fit = max(1, (room - _cut * least) ~/ (least + _gap));
    return (room - fit * _gap) / (fit + _cut);
  }

  @override
  Widget build(BuildContext context) {
    final least = MediaQuery.textScalerOf(context).scale(_least);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24 - _shadow),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EnvelopeGroupHeader(AppLocalizations.of(context).sealedWhenever),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final cardWidth = _cardWidth(width, least);
              // The same widgets either way, so that a card keeps its open
              // sheet when the last letter with a date goes.
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                // Clipped with room for the cards' shadow.
                padding: const EdgeInsets.fromLTRB(
                  _side,
                  _shadow,
                  _side,
                  _shadow,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: wraps ? width - 2 * _side : double.infinity,
                  ),
                  child: Wrap(
                    spacing: _gap,
                    runSpacing: _gap,
                    children: [
                      for (final child in children)
                        SizedBox(
                          key: child.key,
                          width: cardWidth,
                          child: child,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// A sealed letter or capsule that opens when the user chooses: a small
/// envelope, or a stack with the capsule's name, and its "open when…" note.
/// What doesn't fit is cut, but screen readers have all of it.
class WheneverCard extends StatelessWidget {
  const WheneverCard(this.entry, {super.key, required this.onTap});

  final ListEntry<ScheduledMessage> entry;
  final VoidCallback onTap;

  static const _envelope = 44.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = Knit.of(context).letter.copyWith(
      fontSize: 19,
      height: 1.1,
      color: theme.colorScheme.onSurface,
    );
    final name = switch (entry) {
      CapsuleEntry(:final capsule) => capsule.name,
      LetterEntry() => null,
    };
    // Cards are as tall as three lines of a note, so all are the same: a
    // capsule's name takes one.
    final line = MediaQuery.textScalerOf(context).scale(note.fontSize!) * 1.1;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: (3 * line).ceilToDouble()),
            child: Row(
              spacing: 10,
              children: [
                Transform.rotate(
                  angle: -0.05,
                  child: ShutEnvelope(
                    width: _envelope,
                    child: SealedEnvelope(entry, width: _envelope),
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (name != null)
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            height: 1.2,
                          ),
                        ),
                      Text(
                        entry.first.openWhen!,
                        maxLines: name == null ? 3 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: note,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
