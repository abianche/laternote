import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/calendar.dart';
import '../../../core/clock.dart';
import '../../../core/ui/envelope.dart';
import '../../../core/ui/fade_out_bottom.dart';
import '../../../core/ui/growing_scarf.dart';
import '../../../core/ui/sewn_label.dart';
import '../../../core/ui/thread_of_time.dart';
import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
import '../application/capsule_bundles.dart';
import '../application/delete_message_controller.dart';
import '../application/give_letter.dart';
import '../application/open_now_controller.dart';
import '../application/upcoming_messages.dart';
import '../data/capsule.dart';
import '../data/scheduled_message.dart';
import 'countdown.dart';
import 'envelope_tile.dart';
import 'give_letter_dialog.dart';
import 'list_notice.dart';

/// The user's sealed messages. Those with a date hang on a thread that starts
/// today, soonest first: the longer the wait between two, the longer the
/// thread, and the next to open is large. Those that open when the user
/// chooses are pinned below it, and open on a tap, after a confirmation. Pull
/// down to refresh.
///
/// Each shows only when it opens (or its "open when…" note) and the time left.
/// The rest is on a label pulled out from its side, one at a time: the wait as
/// a growing scarf (only with a date), the opening time, when it was sealed, who wrote a received one, and giving (the user's
/// own) and deleting it, until it starts opening. A capsule's letters are a
/// stack, opened or deleted together.
class UpcomingMessagesList extends ConsumerStatefulWidget {
  const UpcomingMessagesList({super.key});

  @override
  ConsumerState<UpcomingMessagesList> createState() =>
      _UpcomingMessagesListState();
}

class _UpcomingMessagesListState extends ConsumerState<UpcomingMessagesList> {
  /// The letter or capsule whose label is pulled out.
  String? _open;

  void _toggle(String id) => setState(() => _open = _open == id ? null : id);

  /// The thread's needle, the letters on it, then the pinned ones.
  Widget _list(List<ListEntry<ScheduledMessage>> entries) {
    final now = ref.watch(clockProvider)();
    // The ones that open when chosen are sorted last.
    final hung = entries
        .where((entry) => !_messageOf(entry).opensWhenChosen)
        .length;
    final starts = hung > 0 ? 1 : 0;
    return ListView.builder(
      padding: const EdgeInsets.only(
        top: 12,
        bottom: FadeOutBottom.listPadding,
      ),
      itemCount: starts + entries.length,
      itemBuilder: (context, index) {
        final i = index - starts;
        if (i < 0) {
          return ThreadStart(AppLocalizations.of(context).sealedToday);
        }
        final entry = entries[i];
        final spot = i < hung ? _spot(i) : null;
        final (id, tile) = switch (entry) {
          LetterEntry(:final letter) => (
            letter.id,
            _MessageTile(
              letter,
              spot: spot,
              open: _open == letter.id,
              onToggle: () => _toggle(letter.id),
            ),
          ),
          CapsuleEntry(:final capsule, :final letters) => (
            capsule.id,
            _CapsuleTile(
              capsule,
              letters,
              spot: spot,
              open: _open == capsule.id,
              onToggle: () => _toggle(capsule.id),
            ),
          ),
        };
        final key = ValueKey(id);
        if (spot == null) {
          return Padding(
            key: key,
            // The first is clear of the thread's last letter.
            padding: EdgeInsets.only(top: i == hung && hung > 0 ? 28 : 6),
            child: tile,
          );
        }
        final above = i == 0 ? now : _messageOf(entries[i - 1]).scheduledFor!;
        return HungOnThread(
          key: key,
          // One opening soon hangs right below the needle.
          days: max(
            0,
            daysBetween(
              above.isBefore(now) ? now : above,
              _messageOf(entry).scheduledFor!,
            ),
          ),
          above: i == 0 ? null : _spot(i - 1),
          spot: spot,
          last: i == hung - 1,
          child: tile,
        );
      },
    );
  }

  /// The next to open hangs in the middle, the others on alternating sides.
  ThreadSpot _spot(int i) => i == 0
      ? ThreadSpot.middle
      : i.isOdd
      ? ThreadSpot.right
      : ThreadSpot.left;

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(upcomingMessagesProvider);
    final l10n = AppLocalizations.of(context);
    // Also keeps the controller alive while a deletion runs.
    ref.listen(deleteMessageControllerProvider, (previous, next) {
      if (!(previous?.isLoading ?? false) || next.isLoading) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              errorMessage(context, next) ??
                  (next.value == DeletedItem.capsule
                      ? l10n.capsuleDeleted
                      : l10n.sealedDeleted),
            ),
          ),
        );
    });
    // Also keeps the notifier alive while a letter is given.
    ref.listen(giveLetterProvider, (previous, next) {
      if (!(previous?.isLoading ?? false) || !next.hasError) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(errorMessage(context, next)!)));
    });
    // Also keeps the controller alive while a letter is opened.
    ref.listen(openNowControllerProvider, (previous, next) {
      if (!(previous?.isLoading ?? false) || next.isLoading) return;
      if (next case AsyncData(value: (:final id, :final isCapsule))) {
        context.go(isCapsule ? Routes.openedCapsule(id) : Routes.message(id));
      } else if (errorMessage(context, next) case final message?) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      }
    });
    Future<void> refresh() => ref.refresh(upcomingMessagesProvider.future);

    final loading = FillScroll(
      child: ListNotice(progress: true, text: l10n.sealedLoading),
    );

    return messages.when(
      data: (list) {
        final entries = bundleCapsules(list, (m) => m.capsule);
        return RefreshIndicator(
          onRefresh: refresh,
          child: entries.isEmpty
              ? FillScroll(
                  child: ListNotice(
                    illustration: const Envelope(
                      width: 120,
                      flap: 1,
                      sealed: false,
                      calm: true,
                      letter: 0.45,
                    ),
                    text: l10n.sealedEmpty,
                  ),
                )
              : _list(entries),
        );
      },
      // A refresh after an error keeps the error; show progress instead.
      error: (_, _) => messages.isLoading
          ? loading
          : RefreshIndicator(
              onRefresh: refresh,
              child: FillScroll(
                child: ListNotice(
                  icon: Icons.error_outline,
                  text: errorMessage(context, messages)!,
                  action: TextButton(
                    onPressed: () => ref.invalidate(upcomingMessagesProvider),
                    child: Text(l10n.commonRetry),
                  ),
                ),
              ),
            ),
      loading: () => loading,
    );
  }
}

/// The letter that says when [entry] opens: a capsule's all open together.
ScheduledMessage _messageOf(ListEntry<ScheduledMessage> entry) =>
    switch (entry) {
      LetterEntry(:final letter) => letter,
      CapsuleEntry(:final letters) => letters.first,
    };

class _MessageTile extends ConsumerWidget {
  const _MessageTile(
    this.message, {
    required this.spot,
    required this.open,
    required this.onToggle,
  });

  final ScheduledMessage message;

  /// Where it hangs on the thread; null if pinned below it.
  final ThreadSpot? spot;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final deleting = ref.watch(deleteMessageControllerProvider).isLoading;
    final giving = ref.watch(giveLetterProvider).isLoading;
    final opening = ref.watch(openNowControllerProvider).isLoading;
    final l10n = AppLocalizations.of(context);
    return _LabelledTile(
      id: message.id,
      message: message,
      sealed: message.createdAt,
      spot: spot,
      open: open,
      onToggle: onToggle,
      title: _opensOn(context, message, now),
      onTap: message.opensWhenChosen && !opening && !deleting
          ? () => _confirmOpen(context, ref)
          : null,
      details: [
        (
          l10n.sealedOn,
          MaterialLocalizations.of(context).formatShortDate(message.createdAt),
        ),
        if (message.sender case final sender?) (l10n.sealedWrittenBy, sender),
      ],
      actions: [
        // Only the user's own letters can be given.
        if (!message.isReceived)
          Builder(
            // Own context so the iPad share sheet points at it.
            builder: (buttonContext) => SewnLabelAction(
              icon: Icons.card_giftcard_outlined,
              text: l10n.sealedGive,
              onPressed: giving || deleting
                  ? null
                  : () => giveLetter(buttonContext, ref, message),
            ),
          ),
        SewnLabelAction(
          icon: Icons.delete_outline,
          text: l10n.commonDelete,
          onPressed: deleting ? null : () => _confirmDelete(context, ref),
        ),
      ],
    );
  }

  Future<void> _confirmOpen(BuildContext context, WidgetRef ref) async {
    // Read before awaiting: this tile may be gone once the dialog closes.
    final controller = ref.read(openNowControllerProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirm(
      context,
      title: l10n.sealedOpenTitle,
      content: l10n.sealedOpenContent,
      action: l10n.sealedOpen,
    );
    if (confirmed) await controller.open(message.id);
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    // Read before awaiting: this tile may be gone once the dialog closes.
    final controller = ref.read(deleteMessageControllerProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirm(
      context,
      title: l10n.sealedDeleteTitle,
      content: l10n.sealedDeleteContent,
      action: l10n.commonDelete,
    );
    if (confirmed) await controller.delete(message.id);
  }
}

/// A sealed capsule: its name, when it opens and how many letters it holds,
/// never who wrote them.
class _CapsuleTile extends ConsumerWidget {
  const _CapsuleTile(
    this.capsule,
    this.letters, {
    required this.spot,
    required this.open,
    required this.onToggle,
  });

  final Capsule capsule;
  final List<ScheduledMessage> letters;

  /// Where it hangs on the thread; null if pinned below it.
  final ThreadSpot? spot;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    // They all open at the same time.
    final first = letters.first;
    final busy =
        ref.watch(deleteMessageControllerProvider).isLoading ||
        ref.watch(openNowControllerProvider).isLoading;
    final count = l10n.inboxGroupCount(letters.length);
    final written = [for (final letter in letters) letter.createdAt]..sort();
    return _LabelledTile(
      id: capsule.id,
      message: first,
      // When the capsule was sealed isn't stored; this is the closest to it.
      sealed: written.last,
      spot: spot,
      stacked: true,
      open: open,
      onToggle: onToggle,
      title: capsule.name,
      subtitle: '$count\n${_opensOn(context, first, now)}',
      onTap: first.opensWhenChosen && !busy
          ? () => _confirmOpen(context, ref)
          : null,
      details: [(l10n.sealedWrittenOn, _writtenOn(context, written))],
      actions: [
        SewnLabelAction(
          icon: Icons.delete_outline,
          text: l10n.commonDelete,
          onPressed: busy ? null : () => _confirmDelete(context, ref),
        ),
      ],
    );
  }

  /// The day its letters were [written], or the first and last one.
  String _writtenOn(BuildContext context, List<DateTime> written) {
    final material = MaterialLocalizations.of(context);
    final first = material.formatShortDate(written.first);
    final last = material.formatShortDate(written.last);
    return first == last
        ? first
        : AppLocalizations.of(context).sealedDateRange(first, last);
  }

  Future<void> _confirmOpen(BuildContext context, WidgetRef ref) async {
    // Read before awaiting: this tile may be gone once the dialog closes.
    final controller = ref.read(openNowControllerProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirm(
      context,
      title: l10n.capsuleOpenTitle,
      content: l10n.capsuleOpenContent,
      action: l10n.sealedOpen,
    );
    if (confirmed) await controller.openCapsule(capsule.id);
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    // Read before awaiting: this tile may be gone once the dialog closes.
    final controller = ref.read(deleteMessageControllerProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirm(
      context,
      title: l10n.capsuleDeleteTitle,
      content: l10n.capsuleDeleteContent(letters.length),
      action: l10n.commonDelete,
    );
    if (confirmed) await controller.deleteCapsule(capsule.id);
  }
}

/// The date [message] opens on, its "open when…" note, or that it is opening
/// soon.
String _opensOn(BuildContext context, ScheduledMessage message, DateTime now) =>
    switch (message.scheduledFor) {
      _ when message.isOpeningSoon(now) => AppLocalizations.of(
        context,
      ).sealedOpeningSoon,
      null => message.openWhen!,
      final at => MaterialLocalizations.of(context).formatShortDate(at),
    };

/// A row with its label: the time left on the row, and the opening time on the
/// label, are those of [message].
class _LabelledTile extends ConsumerWidget {
  const _LabelledTile({
    required this.id,
    required this.message,
    required this.sealed,
    required this.spot,
    this.stacked = false,
    required this.open,
    required this.onToggle,
    required this.title,
    this.subtitle,
    required this.onTap,
    required this.details,
    required this.actions,
  });

  /// The letter's or capsule's, which picks its scarf's yarn.
  final String id;
  final ScheduledMessage message;

  /// When its wait started.
  final DateTime sealed;

  /// Where it hangs on the thread; null if pinned below it.
  final ThreadSpot? spot;

  /// Drawn as several envelopes.
  final bool stacked;
  final bool open;
  final VoidCallback onToggle;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  /// Written on the label after the opening time.
  final List<(String, String)> details;

  /// Left out once the letter is opening: it can't be given or deleted then.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    final openingSoon = message.isOpeningSoon(now);
    final spot = this.spot;
    final width = spot == null ? 56.0 : HungLetter.widthAt(spot);
    final front = stacked ? EnvelopeStack.frontWidth(width) : width;
    final single = openingSoon
        ? _GlowingEnvelope(front)
        : Envelope(width: front, calm: true);
    final envelope = stacked
        ? EnvelopeStack(width: width, front: single)
        : single;
    final note = switch (message.scheduledFor) {
      _ when openingSoon => null,
      null => l10n.sealedTapToOpen,
      final at => l10n.sealedCountdown(
        formatCountdown(l10n, countdownBetween(now, at)),
      ),
    };
    return SewnLabel(
      open: open,
      onToggle: onToggle,
      name: l10n.sealedDetails(title),
      drawing: switch (message.scheduledFor) {
        null => null,
        final opens => GrowingScarf(
          yarn: ScarfYarn.of(id),
          wait: ScarfWait(sealed: sealed, opens: opens, now: now),
        ),
      },
      details: [(l10n.sealedOpens, _opensAt(context, openingSoon)), ...details],
      actions: openingSoon ? const [] : actions,
      child: spot == null
          ? Stack(
              clipBehavior: Clip.none,
              children: [
                EnvelopeTile(
                  margin: EdgeInsets.zero,
                  envelope: envelope,
                  title: title,
                  subtitle: subtitle,
                  note: note,
                  onTap: onTap,
                  trailing: const SizedBox(width: SewnLabel.tabRoom),
                ),
                const Positioned(
                  left: 14,
                  top: -8,
                  child: IgnorePointer(child: SafetyPin()),
                ),
              ],
            )
          : HungLetter(
              spot: spot,
              envelope: envelope,
              heading: spot == ThreadSpot.middle ? l10n.sealedNext : null,
              title: title,
              subtitle: subtitle,
              note: note,
            ),
    );
  }

  /// The opening time, with its date when the row no longer shows it.
  String _opensAt(BuildContext context, bool openingSoon) {
    final l10n = AppLocalizations.of(context);
    final at = message.scheduledFor;
    if (at == null) return l10n.sealedOpensWhenChosen;
    final material = MaterialLocalizations.of(context);
    final time = material.formatTimeOfDay(
      TimeOfDay.fromDateTime(at),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return openingSoon
        ? l10n.deliveryDateTime(material.formatShortDate(at), time)
        : l10n.sealedOpensAt(time);
  }
}

/// Asks before something that can't be undone; [action] names it.
Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String content,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context).commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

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
