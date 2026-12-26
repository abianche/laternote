import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/app_error.dart';
import '../../../core/clock.dart';
import '../../../core/error_message.dart';
import '../../../core/ui/envelope.dart';
import '../../../core/ui/knit.dart';
import '../../../core/ui/stitches.dart';
import '../../../l10n/app_localizations.dart';
import '../application/capsule_bundles.dart';
import '../application/delete_opened_message_controller.dart';
import '../application/inbox.dart';
import '../application/inbox_grouping.dart';
import '../application/inbox_groups.dart';
import '../data/available_message.dart';
import '../data/capsule.dart';
import '../data/inbox_grouping_repository.dart';
import 'delete_opened_message.dart';
import 'envelope_tile.dart';
import 'list_notice.dart';

/// Ready letters: new ones first, then the read archive in groups that can
/// be collapsed, by year written, year opened or place. A capsule is one row,
/// new or read, that leads to its letters. Rows show dates only,
/// and opened letters' places appear only as group names. Rows build lazily;
/// tapping an item opens it, and read ones can be deleted. Pull down to
/// refresh.
class InboxList extends ConsumerWidget {
  const InboxList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(inboxSectionsProvider);
    // Keeps the controller alive while a deletion runs, even once its row
    // is gone.
    ref.watch(deleteOpenedMessageControllerProvider);
    final l10n = AppLocalizations.of(context);
    Future<void> refresh() => ref.refresh(availableMessagesProvider.future);

    final loading = ListNotice(progress: true, text: l10n.inboxLoading);

    return sections.when(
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
        final prefs = ref.watch(inboxGroupingControllerProvider).requireValue;
        final year = ref.watch(clockProvider)().year;
        return RefreshIndicator(
          onRefresh: refresh,
          child: CustomScrollView(
            slivers: [
              const SliverPadding(padding: EdgeInsets.only(top: 4)),
              if (fresh.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: EnvelopeGroupHeader(l10n.inboxNewHeader),
                ),
                SliverList.builder(
                  itemCount: entries.length,
                  itemBuilder: (_, i) => _row(entries[i]),
                ),
              ],
              if (groups.isNotEmpty)
                SliverToBoxAdapter(
                  child: EnvelopeGroupHeader(
                    l10n.inboxReadHeader,
                    trailing: _GroupingMenu(prefs.grouping),
                  ),
                ),
              for (final group in groups)
                ..._group(group, isGroupExpanded(prefs, group, year)),
              // Room for the floating action button.
              const SliverPadding(padding: EdgeInsets.only(bottom: 88)),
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

  /// [group]'s header and, when [expanded], its rows: month labels,
  /// letters and capsules, built only as they scroll into view.
  Iterable<Widget> _group(InboxGroup group, bool expanded) sync* {
    yield SliverToBoxAdapter(
      child: _GroupHeader(group, expanded: expanded),
    );
    if (!expanded) return;
    final rows = <Object>[
      if (group.months case final months?)
        for (final (:month, :rows) in months) ...[month, ...rows]
      else
        ...group.rows,
    ];
    yield SliverList.builder(
      itemCount: rows.length,
      itemBuilder: (_, i) => switch (rows[i]) {
        final InboxRow row => _row(row),
        final month => _MonthLabel(month as DateTime),
      },
    );
  }
}

/// Switches how read letters are grouped.
class _GroupingMenu extends ConsumerWidget {
  const _GroupingMenu(this.current);

  final InboxGrouping current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<InboxGrouping>(
      icon: const Icon(Icons.sort),
      tooltip: l10n.inboxGroupingTooltip,
      initialValue: current,
      onSelected: (grouping) => _save(
        context,
        ref.read(inboxGroupingControllerProvider.notifier).choose(grouping),
      ),
      itemBuilder: (_) => [
        for (final grouping in InboxGrouping.values)
          CheckedPopupMenuItem(
            value: grouping,
            checked: grouping == current,
            child: Text(switch (grouping) {
              InboxGrouping.yearWritten => l10n.inboxGroupingYearWritten,
              InboxGrouping.yearOpened => l10n.inboxGroupingYearOpened,
              InboxGrouping.place => l10n.inboxGroupingPlace,
            }),
          ),
      ],
    );
  }
}

/// A group's name and count in a stitched pill; tapping it expands or
/// collapses the group. Announced as a heading with its expanded state.
class _GroupHeader extends ConsumerWidget {
  const _GroupHeader(this.group, {required this.expanded});

  final InboxGroup group;
  final bool expanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final knit = Knit.of(context);
    final shape = StitchedBorder(
      radius: 999,
      stitch: knit.stitchCalm,
      inset: 4,
    );
    final label = switch (group.label) {
      YearGroupLabel(:final year) => material.formatYear(DateTime(year)),
      PlaceGroupLabel(:final place) => place,
      NoPlaceGroupLabel() => l10n.inboxNoPlace,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: MergeSemantics(
        child: Semantics(
          header: true,
          button: true,
          expanded: expanded,
          child: Material(
            color: knit.fabric,
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              customBorder: shape,
              onTap: () => _save(
                context,
                ref
                    .read(inboxGroupingControllerProvider.notifier)
                    .setExpanded(group.key, !expanded),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l10n.inboxGroupCount(group.letterCount),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      child: const Icon(Icons.expand_more),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The month above its letters in a year that is split.
class _MonthLabel extends StatelessWidget {
  const _MonthLabel(this.month);

  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
      child: Text(
        MaterialLocalizations.of(context).formatMonthYear(month),
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Waits for [saving]; if it fails the choice still applies, and a snack
/// bar says it wasn't saved.
Future<void> _save(BuildContext context, Future<void> saving) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  try {
    await saving;
  } on AppError catch (error) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(appErrorText(l10n, error))));
  }
}

class _InboxTile extends ConsumerWidget {
  const _InboxTile(this.message);

  final InboxItem message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final material = MaterialLocalizations.of(context);
    final l10n = AppLocalizations.of(context);
    final arrived = material.formatShortDate(message.scheduledFor);
    final written = material.formatShortDate(message.createdAt);
    return EnvelopeTile(
      envelope: Envelope(
        width: 56,
        flap: message.isNew ? 0 : 1,
        undone: message.isNew ? 0 : 1,
        stamped: true,
      ),
      title: message.openWhen == null
          ? l10n.inboxArrived(arrived)
          : l10n.inboxOpened(arrived),
      subtitle: switch (message.sender) {
        null => l10n.inboxWrittenOn(written),
        final sender => l10n.inboxFrom(sender, written),
      },
      emphasized: message.isNew,
      faded: !message.isNew,
      // A letter is read once before it can be deleted.
      trailing: message.isNew
          ? null
          : IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.commonDelete,
              onPressed:
                  ref.watch(deleteOpenedMessageControllerProvider).isLoading
                  ? null
                  : () => confirmDeleteOpenedMessage(context, ref, message.id),
            ),
      onTap: () => context.go(Routes.message(message.id)),
    );
  }
}

/// A capsule: its name, when it arrived and how many letters it holds.
/// Tapping it lists them, and opens them all if it is new. Read letters are
/// deleted one by one from their own screens, so it has no delete button.
class _CapsuleTile extends StatelessWidget {
  const _CapsuleTile(this.capsule, this.letters);

  final Capsule capsule;
  final List<InboxItem> letters;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final first = letters.first;
    final arrived = MaterialLocalizations.of(
      context,
    ).formatShortDate(first.scheduledFor);
    return EnvelopeTile(
      envelope: Envelope(
        width: 56,
        flap: first.isNew ? 0 : 1,
        undone: first.isNew ? 0 : 1,
        stamped: true,
      ),
      title: capsule.name,
      subtitle: first.openWhen == null
          ? l10n.inboxArrived(arrived)
          : l10n.inboxOpened(arrived),
      note: l10n.inboxGroupCount(letters.length),
      emphasized: first.isNew,
      faded: !first.isNew,
      onTap: () => context.go(Routes.openedCapsule(capsule.id)),
    );
  }
}
