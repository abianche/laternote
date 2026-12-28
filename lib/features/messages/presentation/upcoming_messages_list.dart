import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/clock.dart';
import '../../../core/ui/envelope.dart';
import '../../../core/ui/sewn_label.dart';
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
import 'large_letter.dart';
import 'list_notice.dart';

/// The user's sealed messages, showing only when each opens (or, for one
/// that opens when the user chooses, its "open when…" note) and the time
/// left. Pull down to refresh. The rest is on a label pulled out from the
/// row, one at a time: the opening time, when it was sealed, who wrote a
/// received one, and giving (the user's own) and deleting it, until it starts
/// opening. One that opens when the user chooses opens on a tap, after a
/// confirmation. A capsule's letters are one row, opened or deleted together.
/// The next to open is shown large, with the same label.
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

  /// Whether entry [i] is the next to open: the first one, since they are
  /// sorted, unless it waits for the user to choose.
  bool _isNext(List<ListEntry<ScheduledMessage>> entries, int i) =>
      i == 0 &&
      switch (entries.first) {
        LetterEntry(:final letter) => !letter.opensWhenChosen,
        CapsuleEntry(:final letters) => !letters.first.opensWhenChosen,
      };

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
              : ListView.builder(
                  padding: const EdgeInsets.only(top: 12, bottom: 16),
                  itemCount: entries.length,
                  itemBuilder: (_, i) => switch (entries[i]) {
                    LetterEntry(:final letter) => _MessageTile(
                      letter,
                      large: _isNext(entries, i),
                      key: ValueKey(letter.id),
                      open: _open == letter.id,
                      onToggle: () => _toggle(letter.id),
                    ),
                    CapsuleEntry(:final capsule, :final letters) =>
                      _CapsuleTile(
                        capsule,
                        letters,
                        large: _isNext(entries, i),
                        key: ValueKey(capsule.id),
                        open: _open == capsule.id,
                        onToggle: () => _toggle(capsule.id),
                      ),
                  },
                ),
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

class _MessageTile extends ConsumerWidget {
  const _MessageTile(
    this.message, {
    super.key,
    required this.large,
    required this.open,
    required this.onToggle,
  });

  final ScheduledMessage message;
  final bool large;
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
      message: message,
      large: large,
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
    super.key,
    required this.large,
    required this.open,
    required this.onToggle,
  });

  final Capsule capsule;
  final List<ScheduledMessage> letters;
  final bool large;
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
    return _LabelledTile(
      message: first,
      large: large,
      open: open,
      onToggle: onToggle,
      title: capsule.name,
      subtitle: '$count\n${_opensOn(context, first, now)}',
      onTap: first.opensWhenChosen && !busy
          ? () => _confirmOpen(context, ref)
          : null,
      details: [(l10n.sealedWrittenOn, _writtenOn(context))],
      actions: [
        SewnLabelAction(
          icon: Icons.delete_outline,
          text: l10n.commonDelete,
          onPressed: busy ? null : () => _confirmDelete(context, ref),
        ),
      ],
    );
  }

  /// The day its letters were written, or the first and last one. When the
  /// capsule was sealed isn't stored.
  String _writtenOn(BuildContext context) {
    final written = [for (final letter in letters) letter.createdAt]..sort();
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
    required this.message,
    required this.large,
    required this.open,
    required this.onToggle,
    required this.title,
    this.subtitle,
    required this.onTap,
    required this.details,
    required this.actions,
  });

  final ScheduledMessage message;
  final bool large;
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
    final width = large ? LargeLetter.width : 56.0;
    final envelope = openingSoon
        ? _GlowingEnvelope(width)
        : Envelope(width: width, calm: true);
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
      details: [(l10n.sealedOpens, _opensAt(context, openingSoon)), ...details],
      actions: openingSoon ? const [] : actions,
      child: large
          ? Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SewnLabel.tabRoom,
                ),
                child: LargeLetter(
                  envelope: envelope,
                  heading: l10n.sealedNext,
                  title: title,
                  note: note,
                  subtitle: subtitle,
                ),
              ),
            )
          : EnvelopeTile(
              margin: EdgeInsets.zero,
              envelope: envelope,
              title: title,
              subtitle: subtitle,
              note: note,
              onTap: onTap,
              trailing: const SizedBox(width: SewnLabel.tabRoom),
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
