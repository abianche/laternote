import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/limits.dart';
import 'package:laternote/features/messages/data/letter_voice_repository.dart';
import 'package:record/record.dart';

void main() {
  late Directory cache;
  late List<String> log;
  late _FakeRecorder recorder;
  late _FakePlayer player;
  late LetterVoiceRepository repository;

  setUp(() {
    cache = Directory.systemTemp.createTempSync('voice_test');
    log = [];
    recorder = _FakeRecorder(log);
    player = _FakePlayer(log);
    repository = LetterVoiceRepository(
      newRecorder: () => recorder,
      newPlayer: () => player,
      preparePlayback: () async {},
      cacheDirectory: () async => cache,
    );
  });

  tearDown(() async {
    await recorder.dispose();
    cache.deleteSync(recursive: true);
  });

  List<File> files() =>
      cache.listSync(recursive: true).whereType<File>().toList();
  final audio = Uint8List.fromList([1, 2, 3]);

  test('checking the permission never prompts', () async {
    await repository.hasPermission();
    await repository.requestPermission();

    expect(recorder.requests, [false, true]);
  });

  test('returns the recording and deletes its file', () async {
    await repository.startRecording(onInterrupted: () {});
    recorder.file!.writeAsBytesSync(audio);

    expect(await repository.stopRecording(), audio);
    expect(files(), isEmpty);
    expect(recorder.config!.encoder, AudioEncoder.aacLc);
    expect(recorder.config!.numChannels, 1);
  });

  for (final (name, size) in [('empty', 0), ('too large', maxAudioBytes + 1)]) {
    test('rejects a recording that is $name', () async {
      await repository.startRecording(onInterrupted: () {});
      recorder.file!.writeAsBytesSync(Uint8List(size));

      await expectLater(
        repository.stopRecording(),
        throwsA(isA<RecordingError>()),
      );
      expect(files(), isEmpty);
    });
  }

  test('tells of an interruption, but not of its own stop', () async {
    var interruptions = 0;
    await repository.startRecording(onInterrupted: () => interruptions++);
    recorder.file!.writeAsBytesSync(audio);
    recorder.states.add(RecordState.record);
    await pumpEventQueue();
    expect(interruptions, 0);

    recorder.states.add(RecordState.pause);
    await pumpEventQueue();
    expect(interruptions, 1);

    await repository.stopRecording();
    recorder.states.add(RecordState.stop);
    await pumpEventQueue();
    expect(interruptions, 1);
  });

  test('a recorder failure becomes an app error', () async {
    recorder.error = PlatformException(code: 'record');

    await expectLater(
      repository.startRecording(onInterrupted: () {}),
      throwsA(isA<RecordingError>()),
    );
  });

  test('gives the microphone level from 0 to 1', () async {
    final levels = <double>[];
    final listening = repository.levels.listen(levels.add);
    for (final db in [double.negativeInfinity, -160.0, -30.0, -10.0, 0.0]) {
      recorder.amplitudes.add(Amplitude(current: db, max: 0));
    }
    await pumpEventQueue();

    expect(levels, [0, 0, 0.5, 1, 1]);
    await listening.cancel();
  });

  test('plays from a file that is deleted on close', () async {
    final playback = await repository.open(audio);

    expect(files().single.readAsBytesSync(), audio);
    expect(playback.duration, const Duration(seconds: 5));

    await playback.close();
    await playback.close();
    expect(files(), isEmpty);
    expect(log, ['open', 'close']);
  });

  test('a seek that fails is a playback error', () async {
    final playback = await repository.open(audio);
    await playback.seek(const Duration(seconds: 3));
    expect(player.seeks, [const Duration(seconds: 3)]);

    // What the plugin throws when it is closed meanwhile.
    player.seeking = () async => throw StateError('No element');
    await expectLater(
      playback.seek(Duration.zero),
      throwsA(isA<PlaybackError>()),
    );
  });

  testWidgets('a seek that never ends is a playback error', (tester) async {
    final playback = await tester.runAsync(() => repository.open(audio));
    player.seeking = () => Completer<void>().future;
    final seeking = expectLater(
      playback!.seek(Duration.zero),
      throwsA(isA<PlaybackError>()),
    );
    await tester.pump(const Duration(seconds: 5));
    await seeking;
  });

  test('closes the player before recording', () async {
    await repository.open(audio);
    await repository.startRecording(onInterrupted: () {});

    expect(log, ['open', 'close', 'record']);
  });

  test('audio that cannot be played leaves no file', () async {
    player.error = PlatformException(code: 'player');

    await expectLater(repository.open(audio), throwsA(isA<PlaybackError>()));
    expect(files(), isEmpty);
  });
}

class _FakeRecorder implements AudioRecorder {
  _FakeRecorder(this.log);

  final List<String> log;
  final requests = <bool>[];
  final states = StreamController<RecordState>.broadcast();
  final amplitudes = StreamController<Amplitude>.broadcast();
  RecordConfig? config;
  File? file;
  Object? error;

  @override
  Future<bool> hasPermission({bool request = true}) async {
    requests.add(request);
    return true;
  }

  @override
  Stream<RecordState> onStateChanged() => states.stream;

  @override
  Future<void> start(RecordConfig config, {required String path}) async {
    if (error case final error?) throw error;
    log.add('record');
    this.config = config;
    file = File(path);
  }

  @override
  Future<String?> stop() async => file?.path;

  @override
  Stream<Amplitude> onAmplitudeChanged(Duration interval) => amplitudes.stream;

  @override
  Future<void> dispose() async {
    await states.close();
    await amplitudes.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePlayer implements AudioPlayer {
  _FakePlayer(this.log);

  final List<String> log;
  Object? error;
  final seeks = <Duration>[];
  Future<void> Function() seeking = () async {};

  @override
  Future<void> seek(Duration position) {
    seeks.add(position);
    return seeking();
  }

  @override
  set positionUpdater(PositionUpdater? positionUpdater) {}

  @override
  Future<Duration?> getCurrentPosition() async => Duration.zero;

  @override
  Future<void> setReleaseMode(ReleaseMode releaseMode) async {}

  @override
  Future<void> setSource(Source source) async {
    if (error case final error?) throw error;
    log.add('open');
  }

  @override
  Future<Duration?> getDuration() async => const Duration(seconds: 5);

  @override
  Future<void> dispose() async {
    // Takes a while, as on a device.
    await Future<void>.delayed(const Duration(milliseconds: 10));
    log.add('close');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
