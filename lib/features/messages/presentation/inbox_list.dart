import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/error_message.dart';
import '../../../core/ui/envelope.dart';
import '../../../core/ui/fade_out_bottom.dart';
import '../../../l10n/app_localizations.dart';
import '../application/capsule_bundles.dart';
import '../application/inbox.dart';
import '../application/inbox_grouping.dart';
import '../application/inbox_groups.dart';
import '../data/available_message.dart';
import '../data/capsule.dart';
import 'envelope_tile.dart';
import 'inbox_text.dart';
import 'large_letter.dart';
import 'list_notice.dart';
import 'memory_quilt.dart';
import 'refresh_letters.dart';

/// Ready letters: new ones first, the newest of them large, then the read ones
/// as a [MemoryQuilt]. A new capsule counts as one letter, large or a row, and
/// leads to its letters. New letters show dates only; tapping one opens it.
/// Rows build lazily. Pull down to refresh.
class InboxList extends ConsumerWidget {
  const InboxList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(inboxSectionsProvider);
    final l10n = AppLocalizations.of(context);
    Future<void> refresh() => refreshLetters(ref);

    final loading = FillScroll(
      child: ListNotice(progress: true, text: l10n.inboxLoading),
    );

    return sections.when(
      // The sections reload when the list they come from is refreshed.
      skipLoadingOnReload: true,
      data: (sections) {
        final (:fresh, :groups) = sections;
        if (fresh.isEmpty && groups.isEmpty) {
          return RefreshIndicator(
            onRefresh: refresh,
            child: FillScroll(
              child: ListNotice(
                illustration: const Opacity(
                  opacity: 0.6,
                  child: Envelope(width: 120, flap: 1, sealed: false),
                ),
                text: l10n.inboxEmpty,
              ),
            ),
          );
        }
        final entries = bundleCapsules(fresh, (m) => m.capsule);
        return RefreshIndicator(
          onRefresh: refresh,
          child: CustomScrollView(
            slivers: [
              const SliverPadding(padding: EdgeInsets.only(top: 4)),
              if (entries.isNotEmpty)
                SliverToBoxAdapter(child: _NewestLetter(entries.first)),
              if (entries.length > 1) ...[
                SliverToBoxAdapter(
                  child: EnvelopeGroupHeader(l10n.inboxNewHeader),
                ),
                SliverList.builder(
                  itemCount: entries.length - 1,
                  itemBuilder: (_, i) => _row(entries[i + 1]),
                ),
              ],
              if (groups.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: EnvelopeGroupHeader(
                    l10n.inboxReadHeader,
                    trailing: const GroupingChoice(),
                  ),
                ),
                MemoryQuilt(groups),
              ],
              const SliverPadding(
                padding: EdgeInsets.only(bottom: FadeOutBottom.listPadding),
              ),
            ],
          ),
        );
      },
      // A refresh after an error keeps the error; show progress instead.
      error: (_, _) => sections.isLoading
          ? loading
          : RefreshIndicator(
              onRefresh: refresh,
              child: FillScroll(
                child: ListNotice(
                  icon: Icons.error_outline,
                  text: errorMessage(context, sections)!,
                  action: TextButton(
                    onPressed: () => ref.invalidate(availableMessagesProvider),
                    child: Text(l10n.commonRetry),
                  ),
                ),
              ),
            ),
      loading: () => loading,
    );
  }

  Widget _row(InboxRow row) => switch (row) {
    LetterEntry(:final letter) => _InboxTile(letter),
    CapsuleEntry(:final capsule, :final letters) => _CapsuleTile(
      capsule,
      letters,
    ),
  };
}

/// The newest new letter or capsule, large. Tapping it opens it, like a row.
class _NewestLetter extends StatelessWidget {
  const _NewestLetter(this.row);

  final InboxRow row;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, note, subtitle, route) = switch (row) {
      LetterEntry(:final letter) => (
        l10n.inboxForYou,
        inboxWrittenText(context, letter),
        inboxArrivalText(context, letter),
        Routes.message(letter.id),
      ),
      CapsuleEntry(:final capsule, :final letters) => (
        capsule.name,
        l10n.inboxGroupCount(letters.length),
        inboxArrivalText(context, letters.first),
        Routes.openedCapsule(capsule.id),
      ),
    };
    return LargeLetter(
      envelope: const Envelope(width: LargeLetter.width, glow: 1),
      title: title,
      note: note,
      subtitle: subtitle,
      hint: l10n.inboxTapToOpen,
      onTap: () => context.go(route),
    );
  }
}

/// A new letter.
class _InboxTile extends StatelessWidget {
  const _InboxTile(this.message);

  final InboxItem message;

  @override
  Widget build(BuildContext context) => EnvelopeTile(
    envelope: const Envelope(width: 56, stamped: true),
    title: inboxArrivalText(context, message),
    subtitle: inboxWrittenText(context, message),
    emphasized: true,
    onTap: () => context.go(Routes.message(message.id)),
  );
}

/// A new capsule: its name, when it arrived and how many letters it holds.
/// Tapping it opens them all and lists them.
class _CapsuleTile extends StatelessWidget {
  const _CapsuleTile(this.capsule, this.letters);

  final Capsule capsule;
  final List<InboxItem> letters;

  @override
  Widget build(BuildContext context) => EnvelopeTile(
    envelope: const Envelope(width: 56, stamped: true),
    title: capsule.name,
    subtitle: inboxArrivalText(context, letters.first),
    note: AppLocalizations.of(context).inboxGroupCount(letters.length),
    emphasized: true,
    onTap: () => context.go(Routes.openedCapsule(capsule.id)),
  );
}
