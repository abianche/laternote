import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../data/available_message.dart';

/// When [letter] arrived, or was opened if the user chose when.
String inboxArrivalText(BuildContext context, InboxItem letter) {
  final l10n = AppLocalizations.of(context);
  final date = MaterialLocalizations.of(
    context,
  ).formatShortDate(letter.scheduledFor);
  return letter.openWhen == null
      ? l10n.inboxArrived(date)
      : l10n.inboxOpened(date);
}

/// When [letter] was written, and by whom unless it is the user's own.
String inboxWrittenText(BuildContext context, InboxItem letter) {
  final l10n = AppLocalizations.of(context);
  final date = MaterialLocalizations.of(
    context,
  ).formatShortDate(letter.createdAt);
  return switch (letter.sender) {
    null => l10n.inboxWrittenOn(date),
    final sender => l10n.inboxFrom(sender, date),
  };
}
