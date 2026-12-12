import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../data/available_message.dart';

/// "Saturday, December 20, 2027 at 9:00 AM (Europe/Rome)" in the device
/// locale. [timezone] is left out when null: while
/// still loading, and in a letter's PDF.
String formatDelivery(BuildContext context, DateTime at, String? timezone) {
  final material = MaterialLocalizations.of(context);
  final time = material.formatTimeOfDay(
    TimeOfDay.fromDateTime(at),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  final zone = timezone == null ? '' : ' ($timezone)';
  final when = AppLocalizations.of(
    context,
  ).deliveryDateTime(material.formatFullDate(at), time);
  return '$when$zone';
}

/// How a ready letter's opening is told: when it was set to open, or, for
/// one sealed to open when the user chose, its "open when…" note and when
/// they opened it. [timezone] is left out when null, as in
/// [formatDelivery].
List<String> openingLines(
  BuildContext context,
  AvailableMessage letter,
  String? timezone,
) {
  final l10n = AppLocalizations.of(context);
  final at = formatDelivery(context, letter.scheduledFor, timezone);
  return switch (letter.openWhen) {
    null => [l10n.messageSetToOpen(at)],
    final note => [note, l10n.messageOpenedWhenChosen(at)],
  };
}
