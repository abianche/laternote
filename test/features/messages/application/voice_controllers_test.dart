import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/limits.dart';
import 'package:laternote/features/messages/application/compose_controllers.dart';
import 'package:laternote/features/messages/application/voice_controllers.dart';
import 'package:laternote/features/messages/data/draft_repository.dart';
import 'package:laternote/features/messages/data/letter_voice_repository.dart';

import '../fake_draft_repository.dart';
import '../fake_letter_voice_repository.dart';

void main() {
  late FakeDraftRepository drafts;
  late FakeLetterVoiceRepository voice;
  late ProviderContainer container;
  late _Disposals disposals;
  late ProviderSubscription<VoiceRecorderState> screen;

  setUp(() async {
    drafts = FakeDraftRepository();
    voice = FakeLetterVoiceRepository();
    disposals = _Disposals();
    container = ProviderContainer.test(
      observers: [disposals],
      overrides: [
        draftRepositoryProvider.overrideWithValue(drafts),
        letterVoiceRepositoryProvider.overrideWithValue(voice),
      ],
    );
    screen = container.listen(voiceRecorderProvider, (_, _) {});
    await container.read(composeDraftProvider.future);
  });

  VoiceRecorder recorder() => container.read(voiceRecorderProvider.notifier);
  RecorderPhase phase() => container.read(voiceRecorderProvider).phase;
  Future<void> start({bool goOn = true}) =>
      recorder().start(explain: () async => goOn);

  test('an allowed microphone is not asked for or explained', () async {
    await recorder().start(explain: () => fail('explained'));

    expect(voice.prompts, 0);
    expect(phase(), RecorderPhase.recording);
  });

  test('giving up at the explanation asks for nothing', () async {
    voice.allowed = false;
    await start(goOn: false);

    expect(voice.prompts, 0);
    expect(phase(), RecorderPhase.idle);
  });

  test('a denied microphone records nothing', () async {
    voice.allowed = false;
    await start();

    expect(
      container.read(voiceRecorderProvider).error,
      isA<MicrophoneDeniedError>(),
    );
    expect(voice.recording, isFalse);
  });

  testWidgets('stops by itself at the longest duration', (tester) async {
    await start();
    await tester.pump(maxVoiceDuration - const Duration(seconds: 1));
    expect(phase(), RecorderPhase.recording);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(phase(), RecorderPhase.idle);
    expect(drafts.audio, voice.recorded);
  });

  test('an interruption keeps what was recorded', () async {
    await start();
    voice.interrupt!();
    await pumpEventQueue();

    expect(phase(), RecorderPhase.idle);
    expect(drafts.audio, voice.recorded);
  });

  test('a recording that fails to end keeps the old one', () async {
    final old = voice.recorded.sublist(1);
    await container.read(composeDraftProvider.notifier).setAudio(old);
    voice.stopError = const RecordingError();
    await start();
    await recorder().stop();

    final state = container.read(voiceRecorderProvider);
    expect(state.phase, RecorderPhase.idle);
    expect(state.error, isA<RecordingError>());
    expect(drafts.audio, old);
  });

  test('leaving the screen saves the recording, then lets go', () async {
    await start();
    screen.close();
    await pumpEventQueue();

    expect(voice.recording, isFalse);
    expect(drafts.audio, voice.recorded);
    expect(
      disposals.providers,
      containsAll([voiceRecorderProvider, composeDraftProvider]),
    );
  });

  test('leaving the screen while it starts records nothing', () async {
    voice.gate = Completer();
    final starting = start();
    await pumpEventQueue();
    screen.close();
    voice.gate!.complete();
    await starting;

    expect(voice.recording, isFalse);
    expect(drafts.audio, isNull);
  });

  test('levels come newest first, also when they repeat', () async {
    voice.levels = Stream.fromIterable([0.5, for (var i = 0; i < 200; i++) 0]);
    final seen = <List<double>>[];
    container.listen(voiceLevelsProvider, (_, next) {
      if (next.value case final levels?) seen.add(levels);
    });
    await pumpEventQueue();

    expect(seen, hasLength(201));
    expect(seen[1], [0, 0.5]);
    expect(seen.last, hasLength(160));
  });

  test('cancelling while it is being saved drops it', () async {
    await start();
    voice.gate = Completer();
    final stopping = recorder().stop();
    await recorder().cancel();
    voice.gate!.complete();
    await stopping;

    expect(phase(), RecorderPhase.idle);
    expect(drafts.audio, isNull);
  });

  group('seeking', () {
    const target = Duration(seconds: 30);
    late FakeVoicePlayback playback;
    late VoicePlayer player;
    late ProviderSubscription<VoicePlayerState> letter;
    late VoicePlayerState Function() state;

    setUp(() async {
      final provider = voicePlayerProvider(voice.recorded);
      letter = container.listen(provider, (_, _) {});
      player = container.read(provider.notifier);
      state = () => container.read(provider);
      await player.seek(target);
      expect(
        voice.opens,
        0,
        reason: 'nothing to seek in before the first play',
      );
      await player.play();
      playback = voice.playback!;
      playback.positionEvents.add(const Duration(seconds: 12));
      await pumpEventQueue();
    });

    void expectAt(Duration position, {required bool playing}) {
      expect(state().position, position);
      expect(state().playing, playing);
      expect(playback.playing, playing);
    }

    test('while playing goes on from there', () async {
      await player.seek(target);

      expect(playback.seeks, [target]);
      expectAt(target, playing: true);
    });

    test('while paused stays paused, and Play starts from there', () async {
      await player.pause();
      await player.seek(target);
      expectAt(target, playing: false);

      await player.play();
      expectAt(target, playing: true);
      expect(playback.seeks, [target]);
    });

    test('before the start goes to the start', () async {
      await player.seek(const Duration(seconds: -3));

      expect(playback.seeks, [Duration.zero]);
      expectAt(Duration.zero, playing: true);
    });

    for (final playing in [true, false]) {
      test('to the end is ready to play again, playing: $playing', () async {
        if (!playing) await player.pause();
        await player.seek(playback.duration);
        expect(playback.seeks, [Duration.zero]);
        expectAt(Duration.zero, playing: false);

        await player.play();
        expectAt(Duration.zero, playing: true);
      });
    }

    test('ignores old positions, and a pause meanwhile still pauses', () async {
      final gate = playback.seekGate = Completer();
      final seeking = player.seek(target);
      playback.positionEvents.add(const Duration(seconds: 13));
      final pausing = player.pause();
      await pumpEventQueue();
      expectAt(target, playing: true);

      gate.complete();
      await seeking;
      await pausing;
      expectAt(target, playing: false);
    });

    test('as the message ends waits there, ready to play', () async {
      final gate = playback.seekGate = Completer();
      final seeking = player.seek(target);
      await pumpEventQueue();
      // The player stops and goes back to the start by itself.
      playback
        ..playing = false
        ..completionEvents.add(null);
      await pumpEventQueue();
      gate.complete();
      await seeking;

      expect(playback.seeks, [target, target]);
      expectAt(target, playing: false);
      await player.play();
      expectAt(target, playing: true);
    });

    test('is dropped quietly when the letter is closed', () async {
      final gate = playback.seekGate = Completer();
      playback.seekError = const PlaybackError();
      final seeking = player.seek(target);
      await pumpEventQueue();
      letter.close();
      await pumpEventQueue();
      expect(playback.closed, isTrue);

      gate.complete();
      await seeking;
    });

    test('that fails leaves the position to a later one', () async {
      await player.pause();
      final gate = playback.seekGate = Completer();
      playback.seekError = const PlaybackError();
      final first = player.seek(target);
      final second = player.seek(const Duration(seconds: 40));
      gate.complete();
      await first;
      playback.seekError = null;
      await second;

      expect(playback.seeks, [target, const Duration(seconds: 40)]);
      expectAt(const Duration(seconds: 40), playing: false);
    });

    test('that fails twice goes back to where the player is', () async {
      playback.seekError = const PlaybackError();
      await Future.wait([
        player.seek(target),
        player.seek(const Duration(seconds: 40)),
      ]);

      expectAt(const Duration(seconds: 12), playing: true);
    });

    test('that fails says so, goes back and can be tried again', () async {
      playback.seekError = const PlaybackError();
      await player.seek(target);
      expect(state().error, isA<PlaybackError>());
      expectAt(const Duration(seconds: 12), playing: true);

      playback.seekError = null;
      await player.seek(target);
      expect(state().error, isNull);
      expectAt(target, playing: true);
    });
  });
}

/// Keeps every provider that was disposed.
final class _Disposals extends ProviderObserver {
  final providers = <Object>[];

  @override
  void didDisposeProvider(ProviderObserverContext context) =>
      providers.add(context.provider);
}
