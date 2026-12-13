// Writes every store screenshot: `dart run tool/screenshots/capture.dart`.
// Add `android` or `ios` to take only that platform's.
//
// Creates its own iOS simulators and Android emulator, runs
// integration_test/screenshots_test.dart on each, screenshots the whole device
// when the test asks, and removes the devices. Sizes: docs/store/listing.md.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart';

import 'devices.dart';

const _name = 'laternote-screenshots';
const _emulatorPort = 5580;
const _systemImage = 'system-images;android-36;google_apis;arm64-v8a';

/// How long `flutter test` may print nothing, long enough for a clean build,
/// before it counts as hung.
const _silenceLimit = Duration(minutes: 5);

final _sdk =
    Platform.environment['ANDROID_HOME'] ??
    '${Platform.environment['HOME']}/Library/Android/sdk';
final _adb = '$_sdk/platform-tools/adb';

/// Removes the devices created so far, newest first.
final _cleanups = <Future<void> Function()>[];

Future<void> main(List<String> args) async {
  if (args.any((platform) => !const ['android', 'ios'].contains(platform))) {
    stderr.writeln('Usage: capture.dart [android] [ios]');
    exit(64);
  }
  bool wanted(String platform) => args.isEmpty || args.contains(platform);

  ProcessSignal.sigint.watch().listen((_) async {
    await _cleanUp();
    exit(130);
  });
  try {
    if (wanted('android')) {
      final emulator = await _startEmulator();
      for (final device in androidDevices) {
        await _adbShell(emulator, 'wm size ${device.width}x${device.height}');
        await _adbShell(emulator, 'wm density ${device.density}');
        await _capture(device, emulator, () => _androidStatusBar(emulator));
      }
      await _cleanUp();
    }
    if (wanted('ios')) {
      for (final device in iosDevices) {
        final id = await _startSimulator(device.simulator);
        await _capture(device, id, () => _iosStatusBar(id));
        await _cleanUp();
      }
    }
  } finally {
    await _cleanUp();
  }
  exit(0); // The signal listener would keep the script running.
}

/// Runs the test on device [id] and writes its screenshots to [device]'s
/// folders.
Future<void> _capture(
  ScreenshotDevice device,
  String id,
  Future<void> Function() setStatusBar,
) async {
  stdout.writeln('${device.folder} (${device.width}x${device.height})');
  var run = await _runTest(device, id, setStatusBar);
  // On a new emulator the first launch can lose or never make its connection to
  // `flutter test`; the next one works.
  if (run.shots.isEmpty) run = await _runTest(device, id, setStatusBar);
  final (:exitCode, :shots) = run;
  if (exitCode != 0 || shots.length != screenshotsPerDevice) {
    throw StateError('${device.folder}: ${shots.length} screenshots');
  }

  // Converted after the test, which doesn't wait for the host.
  final converted = <String, Uint8List>{};
  for (final MapEntry(key: path, value: png) in shots.entries) {
    final shot = decodePng(png)!;
    if (shot.width != device.width || shot.height != device.height) {
      throw StateError('$path is ${shot.width}x${shot.height}');
    }
    // The stores want RGB; both platforms write an alpha channel.
    converted[path] = encodePng(shot.convert(numChannels: 3));
  }
  for (final MapEntry(key: path, value: png) in converted.entries) {
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(png);
  }
  for (final stray in device.strays(converted.keys)) {
    stray.deleteSync();
  }
}

/// Runs the test once, returning the screenshots by the path to write them to.
Future<({int exitCode, Map<String, Uint8List> shots})> _runTest(
  ScreenshotDevice device,
  String id,
  Future<void> Function() setStatusBar,
) async {
  final test = await Process.start('flutter', [
    'test',
    'integration_test/screenshots_test.dart',
    // The app name iPads show. Safe: the device is ours and holds no letters.
    ...['--flavor', 'production', '-d', id],
  ]);
  test.stderr.listen(stderr.add);
  final shots = <String, Uint8List>{};
  final request = RegExp(r'SCREENSHOT (\w+) ([\w-]+)');
  final lines = test.stdout
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .timeout(
        _silenceLimit,
        onTimeout: (sink) {
          stderr.writeln('No output for $_silenceLimit, stopping the test.');
          test.kill();
          sink.close();
        },
      );
  await for (final line in lines) {
    final match = request.firstMatch(line);
    if (match == null) {
      stdout.writeln(line);
      continue;
    }
    await setStatusBar();
    // Let the status bar and the frame reach the screen.
    await Future<void>.delayed(const Duration(seconds: 3));
    shots[device.path(match[1]!, match[2]!)] = device.android
        ? await _run(_adb, ['-s', id, 'exec-out', 'screencap', '-p'])
        : await _simulatorScreenshot(id);
  }
  return (exitCode: await test.exitCode, shots: shots);
}

/// `simctl` only writes screenshots to a file.
Future<Uint8List> _simulatorScreenshot(String id) async {
  final directory = Directory.systemTemp.createTempSync(_name);
  try {
    final file = File('${directory.path}/screenshot.png');
    await _run('xcrun', ['simctl', 'io', id, 'screenshot', file.path]);
    return file.readAsBytesSync();
  } finally {
    directory.deleteSync(recursive: true);
  }
}

/// Boots a new emulator, kept in a temporary folder, and returns its ID.
Future<String> _startEmulator() async {
  const id = 'emulator-$_emulatorPort';
  final devices = utf8.decode(await _run(_adb, ['devices']));
  if (devices.contains(id)) throw StateError('$id is already running');

  final home = Directory.systemTemp.createTempSync(_name);
  _cleanups.add(() async => home.deleteSync(recursive: true));
  final environment = {'ANDROID_AVD_HOME': home.path};
  await _run('$_sdk/cmdline-tools/latest/bin/avdmanager', [
    ...['create', 'avd', '--name', _name, '--package', _systemImage],
    ...['--device', 'medium_phone'],
  ], environment: environment);
  final emulator = await Process.start('$_sdk/emulator/emulator', [
    ...['-avd', _name, '-port', '$_emulatorPort'],
    ...['-no-snapshot', '-no-boot-anim', '-no-audio'],
    // A new emulator gets neither by default, and then app launches can hang.
    ...['-gpu', 'host', '-memory', '4096'],
  ], environment: environment);
  unawaited(emulator.stdout.drain<void>());
  unawaited(emulator.stderr.drain<void>());
  _cleanups.add(() async {
    emulator.kill();
    await emulator.exitCode;
  });

  await _run(_adb, ['-s', id, 'wait-for-device']);
  final deadline = DateTime.now().add(const Duration(minutes: 5));
  while ((await _adbShell(id, 'getprop sys.boot_completed')).trim() != '1') {
    if (DateTime.now().isAfter(deadline)) throw StateError('$id did not boot');
    await Future<void>.delayed(const Duration(seconds: 3));
  }
  // A busy first boot can raise "isn't responding" dialogs.
  await _adbShell(id, 'settings put global hide_error_dialogs 1');
  return id;
}

/// Creates and boots a new simulator of [type] and returns its ID.
Future<String> _startSimulator(String type) async {
  final id = utf8
      .decode(await _run('xcrun', ['simctl', 'create', _name, type]))
      .trim();
  _cleanups.add(() async {
    await Process.run('xcrun', ['simctl', 'shutdown', id]);
    await _run('xcrun', ['simctl', 'delete', id]);
  });
  await _run('xcrun', ['simctl', 'bootstatus', id, '-b']);
  return id;
}

Future<void> _androidStatusBar(String id) async {
  Future<void> demo(String command) => _adbShell(
    id,
    'am broadcast -a com.android.systemui.demo -e command $command',
  );
  // Set every time: a new emulator turns it back off while it settles.
  await _adbShell(id, 'settings put global sysui_demo_allowed 1');
  // Leaving first drops icons left over from an earlier screen size.
  await demo('exit');
  await demo('enter');
  await demo('clock -e hhmm 0941');
  await demo('battery -e level 100 -e plugged false');
  await demo('network -e wifi show -e level 4 -e fully true');
  await demo('notifications -e visible false');
}

Future<void> _iosStatusBar(String id) async {
  Future<void> override(List<String> values) =>
      _run('xcrun', ['simctl', 'status_bar', id, 'override', ...values]);
  await override([
    ...['--dataNetwork', 'wifi', '--wifiBars', '3', '--cellularBars', '4'],
    ...['--batteryState', 'charged', '--batteryLevel', '100'],
  ]);
  // On its own, and last: with other values, iPads show the wrong weekday.
  await override(['--time', statusBarTime(DateTime(2026, 11, 28, 9, 41))]);
}

Future<String> _adbShell(String id, String command) async =>
    utf8.decode(await _run(_adb, ['-s', id, 'shell', command]));

Future<void> _cleanUp() async {
  while (_cleanups.isNotEmpty) {
    await _cleanups.removeLast()();
  }
}

/// Runs a command and returns its standard output.
Future<Uint8List> _run(
  String executable,
  List<String> args, {
  Map<String, String>? environment,
}) async {
  final result = await Process.run(
    executable,
    args,
    environment: environment,
    stdoutEncoding: null,
  );
  if (result.exitCode != 0) {
    throw ProcessException(executable, args, '${result.stderr}');
  }
  return Uint8List.fromList(result.stdout as List<int>);
}
