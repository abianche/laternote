import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/clock.dart';
import '../../../core/ui/envelope.dart';
import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
import '../application/delete_message_controller.dart';
import '../application/give_letter.dart';
import '../application/open_now_controller.dart';
import '../application/upcoming_messages.dart';
import '../data/scheduled_message.dart';
import 'countdown.dart';
import 'delivery_format.dart';
import 'envelope_tile.dart';
import 'give_letter_dialog.dart';
import 'list_notice.dart';

/// The user's sealed messages, showing only when each opens (or, for one
/// that opens when the user chooses, its "open when…" note), when it was
/// sealed and who gave it, for received ones. Pull down to refresh. A
/// message can be deleted until it starts opening, and the user's own can be
/// given to someone until then. One that opens when the user chooses opens
/// on a tap, after a confirmation.
class UpcomingMessagesList extends ConsumerWidget {
  const UpcomingMessagesList({super.key});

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
            content: Text(errorMessage(context, next) ?? l10n.sealedDeleted),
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
      if (next case AsyncData(value: final id?)) {
        context.go(Routes.message(id));
      } else if (errorMessage(context, next) case final message?) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      }
    });
    Future<void> refresh() => ref.refresh(upcomingMessagesProvider.future);

    final loading = ListNotice(progress: true, text: l10n.sealedLoading);

    return messages.when(
      data: (list) => RefreshIndicator(
        onRefresh: refresh,
        child: list.isEmpty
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
                // Room for the floating action button.
                padding: const EdgeInsets.only(top: 12, bottom: 88),
                itemCount: list.length,
                itemBuilder: (context, i) => _MessageTile(list[i]),
              ),
      ),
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
  const _MessageTile(this.message);

  final ScheduledMessage message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final sealed = MaterialLocalizations.of(
      context,
    ).formatShortDate(message.createdAt);
    final openingSoon = message.isOpeningSoon(now);
    final deleting = ref.watch(deleteMessageControllerProvider).isLoading;
    final giving = ref.watch(giveLetterProvider).isLoading;
    final l10n = AppLocalizations.of(context);
    final opening = ref.watch(openNowControllerProvider).isLoading;
    return EnvelopeTile(
      envelope: openingSoon
          ? const _GlowingEnvelope()
          : const Envelope(width: 56, calm: true),
      title: switch ((openingSoon, message.scheduledFor)) {
        (true, _) => l10n.sealedOpeningSoon,
        (false, null) => message.openWhen!,
        (false, final at?) => l10n.sealedOpens(
          formatDelivery(context, at, null),
        ),
      },
      subtitle: switch (message.sender) {
        null => l10n.sealedOn(sealed),
        final sender => l10n.sealedFrom(sender, sealed),
      },
      note: switch ((openingSoon, message.scheduledFor)) {
        (true, _) => null,
        (false, null) => l10n.sealedTapToOpen,
        (false, final at?) => l10n.sealedCountdown(
          formatCountdown(l10n, countdownBetween(now, at)),
        ),
      },
      onTap: message.opensWhenChosen && !opening && !deleting
          ? () => _confirmOpen(context, ref)
          : null,
      // Past its time the letter can't be given or deleted, so don't offer
      // it. Only the user's own letters can be given.
      trailing: openingSoon
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!message.isReceived)
                  Builder(
                    // Own context so the iPad share sheet points at it.
                    builder: (buttonContext) => IconButton(
                      icon: const Icon(Icons.card_giftcard_outlined),
                      tooltip: l10n.sealedGive,
                      onPressed: giving || deleting
                          ? null
                          : () => giveLetter(buttonContext, ref, message),
                    ),
                  ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: l10n.commonDelete,
                  onPressed: deleting
                      ? null
                      : () => _confirmDelete(context, ref),
                ),
              ],
            ),
    );
  }

  Future<void> _confirmOpen(BuildContext context, WidgetRef ref) async {
    // Read before awaiting: this tile may be gone once the dialog closes.
    final controller = ref.read(openNowControllerProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.sealedOpenTitle),
        content: Text(l10n.sealedOpenContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.sealedOpen),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await controller.open(message.id);
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    // Read before awaiting: this tile may be gone once the dialog closes.
    final controller = ref.read(deleteMessageControllerProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.sealedDeleteTitle),
        content: Text(l10n.sealedDeleteContent),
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
    if (confirmed ?? false) {
      await controller.delete(message.id);
    }
  }
}

/// An envelope about to open: its button glows a few times, then stays warm.
class _GlowingEnvelope extends StatefulWidget {
  const _GlowingEnvelope();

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
      width: 56,
      glow: 0.35 + 0.65 * Curves.easeInOut.transform(_pulse.value),
    ),
  );
}
