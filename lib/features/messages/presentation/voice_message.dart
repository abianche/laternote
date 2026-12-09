import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/error_message.dart';
import '../../../core/ui/knit.dart';
import '../../../core/ui/stitches.dart';
import '../../../l10n/app_localizations.dart';
import '../application/voice_controllers.dart';

/// A letter's voice message in a stitched card: a play button and a seam that
/// is sewn as it plays. Pauses when the app goes to the background. [actions]
/// go below, e.g. to take it off the draft.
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
    final duration = player.duration;
    return VoiceCard(
      button: VoiceButton(
        icon: player.playing ? Icons.pause : Icons.play_arrow,
        tooltip: player.playing ? l10n.voicePause : l10n.voicePlay,
        onPressed: player.playing ? notifier.pause : notifier.play,
      ),
      title: l10n.voiceTitle,
      position: player.position,
      duration: duration,
      actions: widget.actions,
    );
  }
}

/// The card shared by playing and recording a voice message. The seam is sewn
/// up to [position] out of [duration], and neither is written out while
/// [duration] is null.
class VoiceCard extends StatelessWidget {
  const VoiceCard({
    super.key,
    required this.button,
    required this.title,
    required this.position,
    required this.duration,
    this.actions = const [],
  });

  final Widget button;
  final String title;
  final Duration position;
  final Duration? duration;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final duration = this.duration;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                button,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: 8),
                      StitchedProgress(
                        duration == null || duration == Duration.zero
                            ? 0
                            : position.inMilliseconds / duration.inMilliseconds,
                      ),
                      if (duration != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          l10n.voiceProgress(_time(position), _time(duration)),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (actions.isNotEmpty)
              Wrap(alignment: WrapAlignment.end, children: actions),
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
String _time(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
