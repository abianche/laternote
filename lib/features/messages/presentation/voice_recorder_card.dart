import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_error.dart';
import '../../../core/error_message.dart';
import '../../../core/limits.dart';
import '../../../l10n/app_localizations.dart';
import '../application/compose_controllers.dart';
import '../application/voice_controllers.dart';
import 'voice_message.dart';

/// Records the draft's voice message, then plays it back with buttons to
/// record it again or remove it.
class VoiceRecorderCard extends ConsumerWidget {
  const VoiceRecorderCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final recorder = ref.watch(voiceRecorderProvider);
    final audio = ref.watch(composeDraftProvider).requireValue.audio;
    ref.listen(voiceRecorderProvider, (previous, next) {
      final error = next.error;
      if (error == null || error == previous?.error) return;
      if (error is MicrophoneDeniedError) {
        _showDenied(context, ref);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(appErrorText(l10n, error))),
        );
      }
    });
    final notifier = ref.read(voiceRecorderProvider.notifier);
    void record() {
      // The keyboard would cover the card.
      FocusManager.instance.primaryFocus?.unfocus();
      notifier.start(explain: () => _explain(context));
    }

    final idle = recorder.phase == RecorderPhase.idle;
    if (recorder.phase == RecorderPhase.recording) {
      return VoiceCard(
        button: VoiceButton(
          icon: Icons.stop,
          tooltip: l10n.voiceStopRecording,
          onPressed: notifier.stop,
        ),
        title: l10n.voiceRecording,
        position: recorder.elapsed,
        duration: maxVoiceDuration,
      );
    }
    // Not while busy: its player has to close before recording starts.
    if (audio != null && idle) {
      return VoiceMessage(
        audio,
        actions: [
          TextButton.icon(
            onPressed: record,
            icon: const Icon(Icons.mic_none),
            label: Text(l10n.voiceRecordAgain),
          ),
          TextButton.icon(
            onPressed: () =>
                ref.read(composeDraftProvider.notifier).setAudio(null),
            icon: const Icon(Icons.close),
            label: Text(l10n.voiceRemove),
          ),
        ],
      );
    }
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: idle ? record : null,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(Icons.mic_none, color: theme.colorScheme.secondary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(l10n.voiceRecord, style: theme.textTheme.bodyLarge),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Says why the microphone is needed, before the system prompt. There is
  /// only one button because the prompt itself asks.
  Future<bool> _explain(BuildContext context) async {
    if (!context.mounted) return false;
    final l10n = AppLocalizations.of(context);
    final goOn = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(l10n.microphoneExplainTitle),
        content: Text(l10n.microphoneExplainBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.microphoneExplainContinue),
          ),
        ],
      ),
    );
    return goOn ?? false;
  }

  Future<void> _showDenied(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final open = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.microphoneDeniedTitle),
        content: Text(l10n.errorMicrophoneDenied),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.microphoneOpenSettings),
          ),
        ],
      ),
    );
    if (open != true || !context.mounted) return;
    await ref.read(voiceRecorderProvider.notifier).openSettings();
  }
}
