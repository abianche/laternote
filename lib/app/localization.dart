import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// App strings plus material_ui's Material, Cupertino and Widgets
/// localizations. Not `AppLocalizations.localizationsDelegates`: that list
/// uses flutter_localizations' Material delegate, which material_ui widgets
/// don't look up.
const appLocalizationsDelegates = <LocalizationsDelegate<Object?>>[
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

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
