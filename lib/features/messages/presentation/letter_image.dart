import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';

/// A letter's attached image, framed in a stitched card. [onRemove], when
/// set, adds a button that takes it off the draft.
class LetterImage extends StatelessWidget {
  const LetterImage(this.image, {super.key, this.onRemove});

  final Uint8List image;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(
                image,
                fit: BoxFit.fitWidth,
                semanticLabel: l10n.letterImageLabel,
                gaplessPlayback: true,
                errorBuilder: (context, _, _) => SizedBox(
                  height: 120,
                  child: Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: theme.colorScheme.onSurfaceVariant,
                      semanticLabel: l10n.letterImageLabel,
                    ),
                  ),
                ),
              ),
            ),
            if (onRemove case final onRemove?)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: onRemove,
                  icon: const Icon(Icons.close),
                  label: Text(l10n.composeRemoveImage),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
