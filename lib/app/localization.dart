import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// English first: Flutter falls back to the first entry for any other
/// device locale.
const appSupportedLocales = AppLocalizations.supportedLocales;

/// The app's strings in the device language, resolved from the device
/// locales the same way `MaterialApp` does, for text built outside widgets.
AppLocalizations deviceLocalizations() => lookupAppLocalizations(
  basicLocaleListResolution(
    WidgetsBinding.instance.platformDispatcher.locales,
    AppLocalizations.supportedLocales,
  ),
);
