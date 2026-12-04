import 'package:material_ui/material_ui.dart';

import '../../../core/ui/knit.dart';
import '../../../l10n/app_localizations.dart';

/// Where a letter was written, handwritten at the top right of its paper.
class LetterPlace extends StatelessWidget {
  const LetterPlace(this.place, {super.key});

  final String place;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Semantics(
      label: AppLocalizations.of(context).messagePlace(place),
      excludeSemantics: true,
      child: Text(
        place,
        style: Knit.of(context).letter,
        textAlign: TextAlign.end,
      ),
    ),
  );
}
