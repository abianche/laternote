import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/calendar.dart';
import '../../../core/clock.dart';
import '../../../core/ui/envelope.dart';
import '../../../core/ui/fade_out_bottom.dart';
import '../../../core/ui/thread_of_time.dart';
import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
import '../application/capsule_bundles.dart';
import '../application/delete_message_controller.dart';
import '../application/give_letter.dart';
import '../application/open_now_controller.dart';
import '../application/upcoming_messages.dart';
import '../data/scheduled_message.dart';
import 'envelope_tile.dart';
import 'give_letter_dialog.dart';
import 'list_notice.dart';
import 'sealed_entry.dart';
import 'sealed_sheet.dart';

/// The user's sealed messages. Those with a date hang on a thread that starts
/// today, soonest first: the longer the wait between two, the longer the
/// thread, and the next to open is large. Those that open when the user
/// chooses are pinned below it. Pull down to refresh.
///
/// Each shows only when it opens (or its "open when…" note) and the time left;
/// a tap opens a sheet with the rest and what can be done with it. A capsule's
/// letters are a stack, opened or deleted together.
class UpcomingMessagesList extends ConsumerWidget {
  const UpcomingMessagesList({super.key});

  /// The thread's needle, the letters on it, then the pinned ones.
  Widget _list(WidgetRef ref, List<ListEntry<ScheduledMessage>> entries) {
    final now = ref.watch(clockProvider)();
    // The ones that open when chosen are sorted last.
    final hung = entries.where((entry) => !entry.first.opensWhenChosen).length;
    final starts = hung > 0 ? 1 : 0;
    return ListView.builder(
      padding: const EdgeInsets.only(
        top: 12,
        bottom: FadeOutBottom.listPadding,
      ),
      itemCount: starts + entries.length,
      // Keeps a row, and its open sheet, when one above it goes.
      findChildIndexCallback: (key) {
        final i = entries.indexWhere((entry) => ValueKey(entry.id) == key);
        return i < 0 ? null : starts + i;
      },
      itemBuilder: (context, index) {
        final i = index - starts;
        if (i < 0) {
          return ThreadStart(AppLocalizations.of(context).sealedToday);
        }
        final entry = entries[i];
        final spot = i < hung ? _spot(i) : null;
        final tile = _SealedTile(entry, spot: spot);
        final key = ValueKey(entry.id);
        if (spot == null) {
          return Padding(
            key: key,
            // The first is clear of the thread's last letter.
            padding: EdgeInsets.only(top: i == hung && hung > 0 ? 28 : 6),
            child: tile,
          );
        }
        final above = i == 0 ? now : entries[i - 1].first.scheduledFor!;
        return HungOnThread(
          key: key,
          // One opening soon hangs right below the needle.
          days: max(
            0,
            daysBetween(
              above.isBefore(now) ? now : above,
              entry.first.scheduledFor!,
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
  Widget build(BuildContext context, WidgetRef ref) {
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
              : _list(ref, entries),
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

/// A sealed letter or capsule in the list. A tap opens its sheet.
class _SealedTile extends ConsumerStatefulWidget {
  const _SealedTile(this.entry, {required this.spot});

  final ListEntry<ScheduledMessage> entry;

  /// Where it hangs on the thread; null if pinned below it.
  final ThreadSpot? spot;

  @override
  ConsumerState<_SealedTile> createState() => _SealedTileState();
}

class _SealedTileState extends ConsumerState<_SealedTile>
    with AutomaticKeepAliveClientMixin {
  /// While its sheet is open, or what was chosen there runs, the row stays
  /// even if it ends up off the screen, as when the device is turned.
  bool _busy = false;

  @override
  bool get wantKeepAlive => _busy;

  /// Closes the sheet with this row, e.g. when home is rebuilt on the Inbox.
  final _gone = Completer<void>();

  @override
  void dispose() {
    _gone.complete();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final _SealedTile(:entry, :spot) = widget;
    final now = ref.watch(clockProvider)();
    final (:title, :subtitle, :note) = sealedText(context, entry, now);
    // One button to screen readers.
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: switch (spot) {
          null => Padding(
            padding: HungLetter.margin,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                EnvelopeTile(
                  margin: EdgeInsets.zero,
                  envelope: SealedEnvelope(entry, width: 56),
                  title: title,
                  subtitle: subtitle,
                  note: note,
                  onTap: _onTap,
                ),
                const Positioned(
                  left: 14,
                  top: -8,
                  child: IgnorePointer(child: SafetyPin()),
                ),
              ],
            ),
          ),
          final spot => HungLetter(
            spot: spot,
            envelope: SealedEnvelope(entry, width: HungLetter.widthAt(spot)),
            heading: spot == ThreadSpot.middle
                ? AppLocalizations.of(context).sealedNext
                : null,
            title: title,
            subtitle: subtitle,
            note: note,
            onTap: _onTap,
          ),
        },
      ),
    );
  }

  Future<void> _onTap() async {
    _busy = true;
    updateKeepAlive();
    try {
      await _showSheet();
    } finally {
      _busy = false;
      if (mounted) updateKeepAlive();
    }
  }

  /// What is seen of the row, or the list when the row is off the screen,
  /// where it has no position.
  Rect _shareOrigin() {
    Rect rectOf(BuildContext context) {
      final box = context.findRenderObject()! as RenderBox;
      return box.localToGlobal(Offset.zero) & box.size;
    }

    final row = rectOf(context);
    final list = rectOf(Scrollable.of(context).context);
    return row.isFinite && row.overlaps(list) ? row.intersect(list) : list;
  }

  /// Does what was chosen once the sheet is closed, so that how it went shows
  /// on the list's snack bar.
  Future<void> _showSheet() async {
    // Read before awaiting: this tile may be gone once the sheet closes.
    final delete = ref.read(deleteMessageControllerProvider.notifier);
    final open = ref.read(openNowControllerProvider.notifier);
    final entry = widget.entry;
    final id = entry.id;
    final action = await showSealedSheet(
      context,
      entry,
      rowGone: _gone.future,
    );
    if (action == SealedAction.give) {
      if (mounted) {
        await giveLetter(context, ref, entry.first, origin: _shareOrigin());
      }
      return;
    }
    switch ((action, entry)) {
      case (SealedAction.delete, LetterEntry()):
        await delete.delete(id);
      case (SealedAction.delete, CapsuleEntry()):
        await delete.deleteCapsule(id);
      case (SealedAction.openNow, LetterEntry()):
        await open.open(id);
      case (SealedAction.openNow, CapsuleEntry()):
        await open.openCapsule(id);
      case (SealedAction.give || null, _):
    }
  }
}
