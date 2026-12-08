// Runs integration_test/screenshots_test.dart on an emulator or simulator and
// screenshots the device each time the test asks:
// `dart run tool/screenshots/capture.dart <device-id> <output-directory>`.
// Set the screen size on the device first (docs/store/listing.md). The test
// build of the development app stays installed: uninstalling it would delete
// that app's letters.
import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart';

Future<void> main(List<String> args) async {
  final [device, output] = args;
  final android = device.startsWith('emulator-');

  // Demo status bar, the same on every run.
  if (android) {
    Future<void> demo(String command) => _run('adb', [
      '-s',
      device,
      'shell',
      'am broadcast -a com.android.systemui.demo -e command $command',
    ]);
    await _run('adb', [
      '-s',
      device,
      'shell',
      'settings put global sysui_demo_allowed 1',
    ]);
    // Leaving first drops icons left over from an earlier run or screen size.
    await demo('exit');
    await demo('enter');
    await demo('clock -e hhmm 0941');
    await demo('battery -e level 100 -e plugged false');
    await demo('network -e wifi show -e level 4 -e fully true');
    await demo('notifications -e visible false');
  } else {
    await _run('xcrun', [
      'simctl',
      'status_bar',
      device,
      'override',
      ...['--time', _statusBarTime(DateTime(2026, 11, 28, 9, 41))],
      ...['--dataNetwork', 'wifi', '--wifiBars', '3'],
      ...['--cellularBars', '4', '--batteryState', 'charged'],
      ...['--batteryLevel', '100'],
    ]);
  }

  final test = await Process.start('flutter', [
    'test',
    'integration_test/screenshots_test.dart',
    ...['--flavor', 'development', '--no-uninstall', '-d', device],
  ]);
  test.stderr.listen(stderr.add);
  final request = RegExp(r'SCREENSHOT (\w+) ([\w-]+)');
  await for (final line
      in test.stdout.transform(utf8.decoder).transform(const LineSplitter())) {
    stdout.writeln(line);
    final match = request.firstMatch(line);
    if (match == null) continue;
    final file = File('$output/${match[1]}/${match[2]}.png')
      ..createSync(recursive: true);
    // Let the frame reach the screen.
    await Future<void>.delayed(const Duration(seconds: 2));
    if (android) {
      final shot = await Process.run('adb', [
        ...['-s', device, 'exec-out', 'screencap', '-p'],
      ], stdoutEncoding: null);
      file.writeAsBytesSync(shot.stdout as List<int>);
    } else {
      await _run('xcrun', ['simctl', 'io', device, 'screenshot', file.path]);
    }
    // The stores want RGB; both devices write an alpha channel.
    final shot = decodePng(file.readAsBytesSync())!;
    file.writeAsBytesSync(encodePng(shot.convert(numChannels: 3)));
  }
  exitCode = await test.exitCode;
}

/// [time] in the one ISO 8601 form simctl accepts, with milliseconds and a UTC
/// offset. A full date also pins the date iPads show.
String _statusBarTime(DateTime time) {
  final offset = time.timeZoneOffset;
  String two(int n) => '$n'.padLeft(2, '0');
  return '${time.toIso8601String()}${offset.isNegative ? '-' : '+'}'
      '${two(offset.inHours.abs())}:${two(offset.inMinutes.abs() % 60)}';
}

Future<void> _run(String executable, List<String> args) async {
  final result = await Process.run(executable, args);
  if (result.exitCode != 0) {
    throw ProcessException(executable, args, '${result.stderr}');
  }
}
