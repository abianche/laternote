import 'package:material_ui/material_ui.dart';

import '../../../core/ui/knit.dart';

/// A message in a list: its envelope, then what is known about it.
class EnvelopeTile extends StatelessWidget {
  const EnvelopeTile({
    super.key,
    required this.envelope,
    required this.title,
    this.subtitle,
    this.note,
    this.trailing,
    this.onTap,
    this.emphasized = false,
    this.margin,
  });

  final Widget envelope;
  final String title;
  final String? subtitle;

  /// A last line, in the letter's ink.
  final String? note;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Bold title, for what hasn't been read.
  final bool emphasized;

  /// The theme's card margin if null.
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitle = this.subtitle;
    final note = this.note;
    return Card(
      margin: margin,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              envelope,
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: emphasized ? FontWeight.w700 : null,
                      ),
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    if (note != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          note,
                          style: Knit.of(context).letter.copyWith(
                            fontSize: 20,
                            height: 1.1,
                            color: theme.colorScheme.tertiary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

/// Header above a group of envelopes.
class EnvelopeGroupHeader extends StatelessWidget {
  const EnvelopeGroupHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
    child: Text(
      text,
      style: Knit.of(
        context,
      ).label.copyWith(color: Theme.of(context).colorScheme.secondary),
    ),
  );
}
