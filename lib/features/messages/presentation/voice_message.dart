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
/// thread that a sewn button moves along. Pauses when the app goes to the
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
  late final AppLifecycleListener _lifecycle;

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
    final duration = player.duration;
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
                                voiceTime(player.position),
                                voiceTime(duration),
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      PlaybackYarn(
                        duration == null || duration == Duration.zero
                            ? 0
                            : player.position.inMilliseconds /
                                  duration.inMilliseconds,
                      ),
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
