import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../data/available_message.dart';

/// "Saturday, December 20, 2027 at 9:00 AM" in the app's language, for a
/// device-local [at].
String formatDelivery(BuildContext context, DateTime at) {
  final material = MaterialLocalizations.of(context);
  final time = material.formatTimeOfDay(
    TimeOfDay.fromDateTime(at),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return AppLocalizations.of(
    context,
  ).deliveryDateTime(material.formatFullDate(at), time);
}

/// How a ready letter's opening is told: when it was set to open, or, for
/// one sealed to open when the user chose, its "open when…" note and when
/// they opened it.
List<String> openingLines(BuildContext context, AvailableMessage letter) {
  final l10n = AppLocalizations.of(context);
  final at = formatDelivery(context, letter.scheduledFor);
  return switch (letter.openWhen) {
    null => [l10n.messageSetToOpen(at)],
    final note => [note, l10n.messageOpenedWhenChosen(at)],
  };
}
