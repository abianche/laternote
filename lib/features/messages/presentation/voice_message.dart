import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/error_message.dart';
import '../../../core/ui/knit.dart';
import '../../../core/ui/stitches.dart';
import '../../../core/ui/yarn_ball.dart';
import '../../../l10n/app_localizations.dart';
import '../application/voice_controllers.dart';

/// A letter's voice message in a stitched card: a play button and a
/// thread that a sewn button moves along, and can be dragged along once the
/// length is known. Pauses when the app goes to the
/// background. [actions] go below, e.g. to take it off the draft.
class VoiceMessage extends ConsumerStatefulWidget {
  const VoiceMessage(this.audio, {super.key, this.actions = const []});

  final Uint8List audio;
  final List<Widget> actions;

  @override
  ConsumerState<VoiceMessage> createState() => _VoiceMessageState();
}

class _VoiceMessageState extends ConsumerState<VoiceMessage>
    with AutomaticKeepAliveClientMixin {
  /// How far a screen reader moves at once.
  static const _step = Duration(seconds: 5);

  late final AppLifecycleListener _lifecycle;

  /// Where the button is while it is dragged, from 0 to 1.
  double? _dragged;

  /// Scrolling away in a lazy list doesn't stop it.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () =>
          ref.read(voicePlayerProvider(widget.audio).notifier).pause(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final provider = voicePlayerProvider(widget.audio);
    final player = ref.watch(provider);
    ref.listen(provider, (previous, next) {
      final error = next.error;
      if (error == null || error == previous?.error) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(appErrorText(l10n, error))));
    });
    final notifier = ref.read(provider.notifier);
    final theme = Theme.of(context);
    // Zero is as good as unknown: there is nowhere to move to.
    final duration = player.duration == Duration.zero ? null : player.duration;
    final position = switch (_dragged) {
      final dragged? when duration != null => duration * dragged,
      _ => player.position,
    };
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                VoiceButton(
                  icon: player.playing ? Icons.pause : Icons.play_arrow,
                  tooltip: player.playing ? l10n.voicePause : l10n.voicePlay,
                  onPressed: player.playing ? notifier.pause : notifier.play,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        children: [
                          Text(
                            l10n.voiceTitle,
                            style: theme.textTheme.bodyLarge,
                          ),
                          if (duration != null)
                            Text(
                              l10n.voiceProgress(
                                voiceTime(position),
                                voiceTime(duration),
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                      if (duration == null)
                        const PlaybackYarn(0)
                      else
                        _slider(l10n, notifier, player.position, duration),
                    ],
                  ),
                ),
              ],
            ),
            if (widget.actions.isNotEmpty)
              Wrap(alignment: WrapAlignment.end, children: widget.actions),
          ],
        ),
      ),
    );
  }

  /// The thread, which screen readers move along in steps.
  Widget _slider(
    AppLocalizations l10n,
    VoicePlayer notifier,
    Duration position,
    Duration duration,
  ) {
    String describe(Duration position) =>
        l10n.voicePosition(voiceTime(position), voiceTime(duration));
    // None to the end, which would go back to the start.
    final next = position + _step;
    final later = next < duration - VoicePlayer.tail ? next : null;
    final earlier = position > _step ? position - _step : Duration.zero;
    final canGoBack = position > Duration.zero;
    return Semantics(
      container: true,
      slider: true,
      label: l10n.voiceSeek,
      value: describe(position),
      increasedValue: later == null ? null : describe(later),
      decreasedValue: canGoBack ? describe(earlier) : null,
      onIncrease: later == null ? null : () => notifier.seek(later),
      onDecrease: canGoBack ? () => notifier.seek(earlier) : null,
      child: PlaybackYarn(
        position.inMilliseconds / duration.inMilliseconds,
        onDrag: (value) => setState(() => _dragged = value),
        onSeek: (value) => notifier.seek(duration * value),
      ),
    );
  }
}

/// A round stitched button, labelled by its [tooltip].
class VoiceButton extends StatelessWidget {
  const VoiceButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: tooltip,
    icon: Icon(icon),
    onPressed: onPressed,
    style: IconButton.styleFrom(
      fixedSize: const Size.square(56),
      shape: StitchedBorder(
        radius: 999,
        stitch: Knit.of(context).thread,
        inset: 4.5,
      ),
    ),
  );
}

/// Minutes and seconds, e.g. 1:05.
String voiceTime(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
