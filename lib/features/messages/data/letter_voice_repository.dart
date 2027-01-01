import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_settings/app_settings.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../../../core/limits.dart';

part 'letter_voice_repository.g.dart';

/// Mono AAC at a speech bit rate: about 1 MB for [maxVoiceDuration]. An
/// interruption, such as a call, pauses the recorder.
const _recordConfig = RecordConfig(bitRate: 64000, numChannels: 1);

/// Where the file being recorded or played lives, inside the app's [cache]
/// directory. The plugins need files; none outlives its recording or playback
/// unless the app is killed, and then the next one replaces it.
Directory voiceDirectory(Directory cache) => Directory('${cache.path}/voice');

/// The only place that uses the microphone and plays audio. Plugin failures
/// are rethrown as [AppError]s.
///
/// Recording and playback share the audio session on iOS, and a player that
/// closes turns it off. So one repository owns both, and waits for the player
/// to close before recording or playing something else.
class LetterVoiceRepository {
  LetterVoiceRepository({
    required this._newRecorder,
    required this._newPlayer,
    required this._preparePlayback,
    required this._cacheDirectory,
  });

  final AudioRecorder Function() _newRecorder;
  final AudioPlayer Function() _newPlayer;
  final Future<void> Function() _preparePlayback;
  final Future<Directory> Function() _cacheDirectory;

  late final AudioRecorder _recorder = _newRecorder();
  StreamSubscription<RecordState>? _recorderStates;
  VoicePlayback? _playback;

  /// Whether the app may use the microphone. Never shows the system prompt.
  Future<bool> hasPermission() => _guard(
    const RecordingError(),
    () => _recorder.hasPermission(request: false),
  );

  /// Shows the system prompt if the OS still allows it, and returns whether
  /// the app may use the microphone.
  Future<bool> requestPermission() =>
      _guard(const RecordingError(), _recorder.hasPermission);

  /// Opens this app's page in the device settings.
  Future<void> openSettings() =>
      _guard(const UnexpectedError(), AppSettings.openAppSettings);

  /// Starts recording. [onInterrupted] is called if the OS pauses or ends it,
  /// e.g. for a call; [stopRecording] still returns what was recorded.
  Future<void> startRecording({required void Function() onInterrupted}) =>
      _guard(const RecordingError(), () async {
        await _playback?.close();
        final file = await _file('recording.m4a');
        await _recorderStates?.cancel();
        _recorderStates = _recorder.onStateChanged().listen(
          (state) {
            if (state != RecordState.record) onInterrupted();
          },
          // A failed recording also ends with a stop state.
          onError: (Object _) {},
        );
        await _recorder.start(_recordConfig, path: file.path);
      });

  /// How loud the microphone is, from 0 (quiet) to 1, ten times a second while
  /// recording. A level the recorder can't read is left out.
  Stream<double> get levels => _recorder
      .onAmplitudeChanged(const Duration(milliseconds: 100))
      // From a quiet room to a voice close to the phone, in dBFS.
      .map((level) => ((level.current + 50) / 40).clamp(0.0, 1.0));

  /// Ends the recording and returns it. Throws a [RecordingError] when there
  /// is nothing in it or it is over [maxAudioBytes].
  Future<Uint8List> stopRecording() => _guard(const RecordingError(), () async {
    await _recorderStates?.cancel();
    await _recorder.stop();
    final file = await _file('recording.m4a');
    final audio = await file.readAsBytes();
    await file.delete();
    if (audio.isEmpty || audio.length > maxAudioBytes) {
      throw const RecordingError();
    }
    return audio;
  });

  /// Ends the recording and deletes it.
  Future<void> cancelRecording() => _guard(const RecordingError(), () async {
    await _recorderStates?.cancel();
    await _recorder.cancel();
  });

  /// Gets [audio] ready to play, closing whatever was open before.
  Future<VoicePlayback> open(Uint8List audio) =>
      _guard(const PlaybackError(), () async {
        await _playback?.close();
        final file = await _file('playback.m4a');
        await file.writeAsBytes(audio, flush: true);
        final player = _newPlayer();
        final playback = _playback = VoicePlayback._(player, file);
        try {
          await _preparePlayback();
          player.positionUpdater = TimerPositionUpdater(
            getPosition: player.getCurrentPosition,
            interval: const Duration(milliseconds: 200),
          );
          // Stays loaded at the end, to be played again.
          await player.setReleaseMode(ReleaseMode.stop);
          await player.setSource(DeviceFileSource(file.path));
          playback._duration = await player.getDuration();
        } on Object {
          await playback.close();
          rethrow;
        }
        return playback;
      });

  Future<File> _file(String name) async {
    final directory = voiceDirectory(await _cacheDirectory());
    await directory.create(recursive: true);
    return File('${directory.path}/$name');
  }
}

/// A voice message loaded in the player. [close] it when done.
class VoicePlayback {
  VoicePlayback._(this._player, this._file);

  final AudioPlayer _player;
  final File _file;
  Future<void>? _closing;

  Duration? _duration;

  /// Null when the player can't tell.
  Duration? get duration => _duration;

  /// Where playback is, a few times a second while playing.
  Stream<Duration> get positions => _player.onPositionChanged;

  /// Fires when playback reaches the end; [play] then starts over.
  Stream<void> get completions => _player.onPlayerComplete;

  Future<void> play() => _guard(const PlaybackError(), _player.resume);

  Future<void> pause() => _guard(const PlaybackError(), _player.pause);

  /// Moves to [position], playing or paused as before.
  Future<void> seek(Duration position) async {
    try {
      // The plugin waits much longer for a player that broke.
      await _player.seek(position).timeout(const Duration(seconds: 5));
    } on Object {
      // Also the plugin's StateError when it is closed meanwhile.
      throw const PlaybackError();
    }
  }

  /// Stops playing and deletes the file it played from. Never fails: there is
  /// nothing the user could do about it.
  Future<void> close() => _closing ??= () async {
    try {
      await _player.dispose();
    } on Object {
      // The file still has to go.
    }
    try {
      await _file.delete();
    } on FileSystemException {
      // Already deleted with the draft or by the OS.
    }
  }();
}

/// Runs [action], rethrowing anything but an [AppError] as [error].
Future<T> _guard<T>(AppError error, Future<T> Function() action) async {
  try {
    return await action();
  } on AppError {
    rethrow;
  } on Exception {
    // PlatformException, player and I/O failures.
    throw error;
  }
}

@Riverpod(keepAlive: true)
LetterVoiceRepository letterVoiceRepository(Ref ref) => LetterVoiceRepository(
  newRecorder: AudioRecorder.new,
  newPlayer: AudioPlayer.new,
  // Recording leaves iOS in its own audio mode; this goes back to the one for
  // playback, which is also heard with the silent switch on.
  preparePlayback: () => AudioPlayer.global.setAudioContext(AudioContext()),
  cacheDirectory: getApplicationCacheDirectory,
);
