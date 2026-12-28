import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/ui/envelope.dart';
import '../../../l10n/app_localizations.dart';
import '../application/capsule_bundles.dart';
import '../data/scheduled_message.dart';
import 'countdown.dart';

/// What is the same for a sealed letter and a sealed capsule.
extension SealedEntry on ListEntry<ScheduledMessage> {
  /// The letter's or the capsule's.
  String get id => switch (this) {
    LetterEntry(:final letter) => letter.id,
    CapsuleEntry(:final capsule) => capsule.id,
  };

  /// The letter that says when it opens: a capsule's all open together.
  ScheduledMessage get first => switch (this) {
    LetterEntry(:final letter) => letter,
    CapsuleEntry(:final letters) => letters.first,
  };
}

/// What names a sealed [entry], in the list and on its sheet: when it opens
/// (or its "open when…" note), or a capsule's name with how many letters it
/// holds, then the time left.
({String title, String? subtitle, String? note}) sealedText(
  BuildContext context,
  ListEntry<ScheduledMessage> entry,
  DateTime now,
) {
  final l10n = AppLocalizations.of(context);
  final at = entry.first.scheduledFor;
  final openingSoon = entry.first.isOpeningSoon(now);
  final opens = switch (at) {
    _ when openingSoon => l10n.sealedOpeningSoon,
    null => entry.first.openWhen!,
    final at => MaterialLocalizations.of(context).formatShortDate(at),
  };
  final note = at == null || openingSoon
      ? null
      : l10n.sealedCountdown(formatCountdown(l10n, countdownBetween(now, at)));
  return switch (entry) {
    LetterEntry() => (title: opens, subtitle: null, note: note),
    CapsuleEntry(:final capsule, :final letters) => (
      title: capsule.name,
      subtitle: '${l10n.inboxGroupCount(letters.length)}\n$opens',
      note: note,
    ),
  };
}

/// The envelope of a sealed [entry]: a stack for a capsule, glowing once it is
/// opening soon.
class SealedEnvelope extends ConsumerWidget {
  const SealedEnvelope(this.entry, {super.key, required this.width});

  final ListEntry<ScheduledMessage> entry;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stacked = entry is CapsuleEntry;
    final front = stacked ? EnvelopeStack.frontWidth(width) : width;
    final single = entry.first.isOpeningSoon(ref.watch(clockProvider)())
        ? _GlowingEnvelope(front)
        : Envelope(width: front, calm: true);
    return stacked ? EnvelopeStack(width: width, front: single) : single;
  }
}

/// An envelope about to open: its button glows a few times, then stays warm.
class _GlowingEnvelope extends StatefulWidget {
  const _GlowingEnvelope(this.width);

  final double width;

  @override
  State<_GlowingEnvelope> createState() => _GlowingEnvelopeState();
}

class _GlowingEnvelopeState extends State<_GlowingEnvelope>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.value = 1;
    } else if (!_pulse.isAnimating && _pulse.value == 0) {
      // A cancelled ticker (on dispose) never completes this future.
      _pulse.repeat(reverse: true, count: 6).then((_) {
        if (mounted) _pulse.value = 1;
      });
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _pulse,
    builder: (context, _) => Envelope(
      width: widget.width,
      glow: 0.35 + 0.65 * Curves.easeInOut.transform(_pulse.value),
    ),
  );
}
