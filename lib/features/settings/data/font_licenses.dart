import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the bundled fonts to the license page; Flutter adds the packages
/// itself. The texts are only read when the page opens.
void registerFontLicenses() => LicenseRegistry.addLicense(() async* {
  for (final font in ['Caveat', 'Fredoka']) {
    final text = await rootBundle.loadString('assets/fonts/$font-OFL.txt');
    yield LicenseEntryWithLineBreaks([font], text);
  }
});
