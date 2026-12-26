// The store screenshot sizes (docs/store/listing.md) and where each is written.
import 'dart:io';

/// Eight screens in two languages.
const screenshotsPerDevice = 16;

/// A size to capture. [folder] is its name in the store folders or files.
sealed class ScreenshotDevice {
  const ScreenshotDevice(this.folder, this.width, this.height);

  final String folder;
  final int width;
  final int height;

  bool get android;

  /// Where the screenshot [name] in [language] ('en' or 'it') is written.
  String path(String language, String name);

  /// This size's screenshots in the store folders that aren't in [paths], e.g.
  /// of a renamed screen. fastlane would upload them too.
  List<File> strays(Iterable<String> paths) => [
    for (final language in ['en', 'it'])
      if (File(path(language, '')).parent case final folder
          when folder.existsSync())
        for (final file in folder.listSync().whereType<File>())
          if (file.path.startsWith(path(language, '').replaceAll('.png', '')) &&
              file.path.endsWith('.png') &&
              !paths.contains(file.path))
            file,
  ];
}

class AndroidDevice extends ScreenshotDevice {
  const AndroidDevice(super.folder, super.width, super.height, this.density);

  final int density;

  @override
  bool get android => true;

  @override
  String path(String language, String name) {
    final locale = const {'en': 'en-US', 'it': 'it-IT'}[language]!;
    return 'android/fastlane/metadata/android/$locale/images/$folder/$name.png';
  }
}

class IosDevice extends ScreenshotDevice {
  const IosDevice(super.folder, super.width, super.height, this.simulator);

  /// The simulator device type with this screen size.
  final String simulator;

  @override
  bool get android => false;

  @override
  String path(String language, String name) {
    final locale = const {'en': 'en-US', 'it': 'it'}[language]!;
    // fastlane reads no folders below the language.
    return 'ios/fastlane/screenshots/$locale/$folder-$name.png';
  }
}

const androidDevices = [
  AndroidDevice('phoneScreenshots', 1080, 1920, 420),
  AndroidDevice('sevenInchScreenshots', 1440, 2560, 320),
  AndroidDevice('tenInchScreenshots', 1800, 3200, 320),
];

const iosDevices = [
  IosDevice('iphone-6.3', 1206, 2622, 'iPhone 18 Pro'),
  IosDevice('iphone-6.9', 1320, 2868, 'iPhone 18 Pro Max'),
  IosDevice('ipad-13', 2064, 2752, 'iPad Pro 13-inch (M5)'),
];

/// [time] in the one ISO 8601 form `simctl status_bar` accepts, with
/// milliseconds and a UTC offset. A full date also sets the date iPads show.
String statusBarTime(DateTime time) {
  final offset = time.timeZoneOffset;
  String two(int n) => '$n'.padLeft(2, '0');
  return '${time.toIso8601String()}${offset.isNegative ? '-' : '+'}'
      '${two(offset.inHours.abs())}:${two(offset.inMinutes.abs() % 60)}';
}
