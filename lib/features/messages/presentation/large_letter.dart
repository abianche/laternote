import 'package:material_ui/material_ui.dart';

import '../../../core/ui/envelope.dart';
import '../../../core/ui/knit.dart';

/// The letter a list puts first, shown large: its envelope, then what is known
/// about it. Read as one by screen readers, and a button if it has [onTap].
class LargeLetter extends StatelessWidget {
  const LargeLetter({
    super.key,
    required this.envelope,
    required this.title,
    this.heading,
    this.note,
    this.subtitle,
    this.hint,
    this.onTap,
  });

  /// The width [envelope] must have.
  static const width = 168.0;

  final Widget envelope;

  /// A small line above everything.
  final String? heading;
  final String title;

  /// Handwritten.
  final String? note;
  final String? subtitle;

  /// What a tap does.
  final String? hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final knit = Knit.of(context);
    final quiet = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (heading case final heading?)
            Text(
              heading,
              textAlign: TextAlign.center,
              style: knit.label.copyWith(color: theme.colorScheme.secondary),
            ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
          // Without the drawing's room for an open flap.
          Center(
            child: SizedBox(
              width: width,
              height: width * Envelope.body,
              child: OverflowBox(
                alignment: Alignment.bottomCenter,
                maxHeight: width * Envelope.aspect,
                child: envelope,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (note case final note?)
            Text(
              note,
              textAlign: TextAlign.center,
              style: knit.letter.copyWith(color: theme.colorScheme.onSurface),
            ),
          if (subtitle case final subtitle?)
            Text(subtitle, textAlign: TextAlign.center, style: quiet),
          if (hint case final hint?)
            Text(hint, textAlign: TextAlign.center, style: quiet),
        ],
      ),
    );
    return MergeSemantics(
      child: onTap == null
          ? content
          : Semantics(
              button: true,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(onTap: onTap, child: content),
              ),
            ),
    );
  }
}
