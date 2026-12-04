// Regenerates assets/branding/ and the store art. Needs the Flutter engine to paint, so it runs
// as a test: `flutter test tool/branding/render_test.dart`, then the
// launcher icon and splash generators (see assets/branding/README.md).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'branding.dart';

void main() {
  test('render branding', () async {
    for (final MapEntry(:key, :value) in (await renderBranding()).entries) {
      File('assets/branding/$key')
        ..createSync(recursive: true)
        ..writeAsBytesSync(value);
    }
  });

  test('render feature graphic', () async {
    File(
      'docs/store/feature-graphic.png',
    ).writeAsBytesSync(await renderFeatureGraphic());
  });

  test('render App Store header and search art', () async {
    File(
      'docs/store/app-store-header.png',
    ).writeAsBytesSync(await renderAppStoreHeader());
    File(
      'docs/store/app-store-search.png',
    ).writeAsBytesSync(await renderAppStoreSearch());
  });
}
