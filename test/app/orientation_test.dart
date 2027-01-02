import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an iPhone allows portrait only, an iPad every orientation', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    List<String?> orientations(String key) =>
        RegExp(r'<string>(\w+)</string>')
            .allMatches(
              RegExp(
                '<key>$key</key>\\s*<array>(.*?)</array>',
                dotAll: true,
              ).firstMatch(plist)![1]!,
            )
            .map((match) => match[1])
            .toList();

    expect(orientations('UISupportedInterfaceOrientations'), [
      'UIInterfaceOrientationPortrait',
    ]);
    expect(orientations('UISupportedInterfaceOrientations~ipad'), hasLength(4));
  });

  test('the Android activity is in portrait', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final activity = RegExp(
      r'<activity\s[^>]*android:name="\.MainActivity"[^>]*>',
    ).firstMatch(manifest)![0];

    expect(activity, contains('android:screenOrientation="portrait"'));
  });
}
