import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/ui/envelope.dart';
import '../../../core/ui/growing_scarf.dart';
import '../../../core/ui/knit.dart';
import '../../../core/ui/stitches.dart';
import '../../../l10n/app_localizations.dart';
import '../application/capsule_bundles.dart';
import '../application/delete_message_controller.dart';
import '../application/give_letter.dart';
import '../application/open_now_controller.dart';
import '../application/upcoming_messages.dart';
import '../data/scheduled_message.dart';
import 'sealed_entry.dart';

/// What can be done with a sealed letter or capsule from its sheet.
enum SealedAction { give, delete, openNow }

/// Shows the details of a sealed [entry] in a sheet from the bottom. Returns
/// what to do with it, already confirmed, or null if it was just closed. It
/// closes by itself once [rowGone] completes: nothing would be left to act on
/// the choice.
Future<SealedAction?> showSealedSheet(
  BuildContext context,
  ListEntry<ScheduledMessage> entry, {
  required Future<void> rowGone,
}) {
  final colors = Theme.of(context).colorScheme;
  return showModalBottomSheet<SealedAction>(
    context: context,
    showDragHandle: true,
    // As tall as its content, up to here, so there is always room to tap
    // outside.
    scrollControlDisabledMaxHeightRatio: 0.9,
    backgroundColor: colors.surfaceContainerLowest,
    shape: StitchedBorder(
      radius: 28,
      stitch: Knit.of(context).stitch,
      inset: 9,
      openBottom: true,
    ),
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (_) => _SealedSheet(entry, rowGone),
  );
}

/// Follows the list: it closes once the letter is no longer sealed, and drops
/// its actions once the letter is opening soon.
class _SealedSheet extends ConsumerStatefulWidget {
  const _SealedSheet(this.entry, this.rowGone);

  final ListEntry<ScheduledMessage> entry;
  final Future<void> rowGone;

  @override
  ConsumerState<_SealedSheet> createState() => _SealedSheetState();
}

class _SealedSheetState extends ConsumerState<_SealedSheet> {
  /// As last seen in the list.
  late ListEntry<ScheduledMessage> _entry = widget.entry;

  /// Asks to confirm the deletion.
  Route<bool>? _question;

  Timer? _opening;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    unawaited(
      widget.rowGone.then((_) {
        if (mounted) _close();
      }),
    );
    _waitForOpening();
    // The timer may stand still while the device sleeps.
    _lifecycle = AppLifecycleListener(
      onResume: () => setState(_waitForOpening),
    );
  }

  @override
  void dispose() {
    _opening?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  /// Rebuilds when the letter's time comes.
  void _waitForOpening() {
    _opening?.cancel();
    final now = ref.read(clockProvider)();
    final at = _entry.first.scheduledFor;
    if (at == null || !at.isAfter(now)) return;
    _opening = Timer(at.difference(now), () => setState(_waitForOpening));
  }

  ListEntry<ScheduledMessage>? _find(List<ScheduledMessage> list) =>
      bundleCapsules(
        list,
        (m) => m.capsule,
      ).where((entry) => entry.id == widget.entry.id).firstOrNull;

  /// Closes the sheet and the question above it, but not a screen that was
  /// opened over them, such as a letter from its notification.
  void _close() {
    final navigator = Navigator.of(context);
    final sheet = ModalRoute.of(context)!;
    if (_question case final question? when question.isActive) {
      navigator.removeRoute(question);
    }
    if (sheet.isCurrent) {
      navigator.pop();
    } else if (sheet.isActive) {
      navigator.removeRoute(sheet);
    }
  }

  Future<void> _confirmDelete() async {
    final l10n = AppLocalizations.of(context);
    final (title, content) = switch (_entry) {
      LetterEntry() => (l10n.sealedDeleteTitle, l10n.sealedDeleteContent),
      CapsuleEntry(:final letters) => (
        l10n.capsuleDeleteTitle,
        l10n.capsuleDeleteContent(letters.length),
      ),
    };
    final question = _question = DialogRoute<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    final confirmed = await Navigator.of(context).push(question);
    if ((confirmed ?? false) && mounted) _choose(SealedAction.delete);
  }

  void _choose(SealedAction action) => Navigator.pop(context, action);

  @override
  Widget build(BuildContext context) {
    ref.listen(upcomingMessagesProvider, (_, next) {
      if (next.value case final list? when _find(list) == null) _close();
    });
    if (ref.watch(upcomingMessagesProvider).value case final list?) {
      _entry = _find(list) ?? _entry;
    }
    final now = ref.watch(clockProvider)();
    final busy =
        ref.watch(deleteMessageControllerProvider).isLoading ||
        ref.watch(giveLetterProvider).isLoading ||
        ref.watch(openNowControllerProvider).isLoading;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final first = _entry.first;
    final openingSoon = first.isOpeningSoon(now);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(_entry, now),
            if (first.scheduledFor case final opens?)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: GrowingScarf(
                  yarn: ScarfYarn.of(_entry.id),
                  wait: ScarfWait(
                    sealed: _waitStart(_entry),
                    opens: opens,
                    now: now,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            for (final (name, value) in _details(context, now))
              _Detail(name, value),
            if (first.opensWhenChosen) ...[
              const SizedBox(height: 16),
              Text(
                _entry is CapsuleEntry
                    ? l10n.capsuleOpenContent
                    : l10n.sealedOpenContent,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: busy ? null : () => _choose(SealedAction.openNow),
                child: Text(l10n.sealedOpenNow),
              ),
            ],
            if (!openingSoon) ...[
              const SizedBox(height: 16),
              _Actions([
                // Only the user's own letters can be given.
                if (_entry is LetterEntry && !first.isReceived)
                  _action(
                    Icons.card_giftcard_outlined,
                    l10n.sealedGive,
                    busy ? null : () => _choose(SealedAction.give),
                  ),
                _action(
                  Icons.delete_outline,
                  l10n.commonDelete,
                  busy ? null : _confirmDelete,
                ),
              ]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _action(IconData icon, String text, VoidCallback? onPressed) {
    final colors = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        iconColor: colors.primary,
        // A pill with a seam inside its outline.
        shape: StitchedBorder(
          radius: 999,
          stitch: colors.outlineVariant,
          inset: 7,
        ),
      ),
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(text),
    );
  }

  /// When the wait started. When a capsule was sealed isn't stored; its last
  /// letter is the closest to it.
  DateTime _waitStart(ListEntry<ScheduledMessage> entry) => switch (entry) {
    LetterEntry(:final letter) => letter.createdAt,
    CapsuleEntry(:final letters) =>
      letters.map((l) => l.createdAt).reduce((a, b) => a.isAfter(b) ? a : b),
  };

  /// Each with its value. A capsule's never say who wrote in it.
  List<(String, String)> _details(BuildContext context, DateTime now) {
    final l10n = AppLocalizations.of(context);
    return [
      (l10n.sealedOpens, _opensAt(context, now)),
      ...switch (_entry) {
        LetterEntry(:final letter) => [
          (
            l10n.sealedOn,
            MaterialLocalizations.of(context).formatShortDate(letter.createdAt),
          ),
          if (letter.sender case final sender?) (l10n.sealedWrittenBy, sender),
        ],
        CapsuleEntry(:final letters) => [
          (l10n.sealedWrittenOn, _writtenOn(context, letters)),
        ],
      },
    ];
  }

  /// The opening time, with its date once the title no longer shows it.
  String _opensAt(BuildContext context, DateTime now) {
    final l10n = AppLocalizations.of(context);
    final at = _entry.first.scheduledFor;
    if (at == null) return l10n.sealedOpensWhenChosen;
    final material = MaterialLocalizations.of(context);
    final time = material.formatTimeOfDay(
      TimeOfDay.fromDateTime(at),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return _entry.first.isOpeningSoon(now)
        ? l10n.deliveryDateTime(material.formatShortDate(at), time)
        : l10n.sealedOpensAt(time);
  }

  /// The day a capsule's [letters] were written, or the first and last one.
  String _writtenOn(BuildContext context, List<ScheduledMessage> letters) {
    final material = MaterialLocalizations.of(context);
    final written = [for (final letter in letters) letter.createdAt]..sort();
    final first = material.formatShortDate(written.first);
    final last = material.formatShortDate(written.last);
    return first == last
        ? first
        : AppLocalizations.of(context).sealedDateRange(first, last);
  }
}

/// The envelope, with what names it beside it.
class _Header extends StatelessWidget {
  const _Header(this.entry, this.now);

  final ListEntry<ScheduledMessage> entry;
  final DateTime now;

  static const _envelope = 76.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (:title, :subtitle, :note) = sealedText(context, entry, now);
    return MergeSemantics(
      child: Semantics(
        header: true,
        child: Row(
          spacing: 16,
          children: [
            ShutEnvelope(
              width: _envelope,
              child: SealedEnvelope(entry, width: _envelope),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleLarge),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (note != null)
                    Text(
                      note,
                      style: Knit.of(context).letter.copyWith(
                        height: 1.1,
                        color: theme.colorScheme.tertiary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A line that says [value] for [name], or two when they don't fit in one.
class _Detail extends StatelessWidget {
  const _Detail(this.name, this.value);

  final String name;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: MergeSemantics(
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(
              name,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(value, style: theme.textTheme.titleSmall),
          ],
        ),
      ),
    );
  }
}

/// [buttons] side by side, or one below the other when large text needs it.
class _Actions extends StatelessWidget {
  const _Actions(this.buttons);

  final List<Widget> buttons;

  /// Enough for an icon and a word at the normal text size.
  static const _buttonWidth = 130.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final needed =
          MediaQuery.textScalerOf(context).scale(_buttonWidth) * buttons.length;
      return constraints.maxWidth < needed
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: buttons,
            )
          : Row(
              spacing: 12,
              children: [
                for (final button in buttons) Expanded(child: button),
              ],
            );
    },
  );
}
