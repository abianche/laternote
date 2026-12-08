import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/features/settings/data/font_licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('registers the licenses of Caveat and Fredoka', () async {
    addTearDown(LicenseRegistry.reset);
    registerFontLicenses();

    final texts = {
      await for (final entry in LicenseRegistry.licenses)
        entry.packages.single: entry.paragraphs.map((p) => p.text).join('\n'),
    };

    expect(texts.keys, unorderedEquals(['Caveat', 'Fredoka']));
    for (final MapEntry(key: font, value: text) in texts.entries) {
      expect(text, contains('The $font Project Authors'));
      expect(text, contains('SIL OPEN FONT LICENSE'));
    }
  });
}
