import 'dart:math';

import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/app_error.dart';
import '../../../core/error_message.dart';
import '../../../core/ui/fade_out_bottom.dart';
import '../../../core/ui/knit.dart';
import '../../../core/ui/quilt_patch.dart';
import '../../../core/ui/stitches.dart';
import '../../../l10n/app_localizations.dart';
import '../application/capsule_bundles.dart';
import '../application/inbox_grouping.dart';
import '../application/inbox_groups.dart';
import '../data/inbox_grouping_repository.dart';
import 'inbox_text.dart';

/// How the quilt is grouped, as a stitched line that opens a menu with every
/// way. For the end of the quilt's header.
class GroupingChoice extends ConsumerWidget {
  const GroupingChoice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // The quilt is shown only once the grouping is known.
    final current = ref.watch(inboxGroupingControllerProvider).requireValue;
    return Semantics(
      container: true,
      label: l10n.inboxGroupingLabel,
      value: _name(l10n, current),
      child: PopupMenuButton<InboxGrouping>(
        // The label above says it.
        tooltip: '',
        position: PopupMenuPosition.under,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        popUpAnimationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : null,
        onSelected: (grouping) => _choose(context, ref, grouping),
        itemBuilder: (_) => [
          for (final grouping in InboxGrouping.values)
            CheckedPopupMenuItem(
              value: grouping,
              checked: grouping == current,
              child: Text(_name(l10n, grouping)),
            ),
        ],
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: StitchedUnderline(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        _name(l10n, current),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.expand_more,
                      color: theme.colorScheme.onSurface,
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

  String _name(AppLocalizations l10n, InboxGrouping grouping) =>
      switch (grouping) {
        InboxGrouping.yearWritten => l10n.inboxGroupingYearWritten,
        InboxGrouping.yearOpened => l10n.inboxGroupingYearOpened,
        InboxGrouping.place => l10n.inboxGroupingPlace,
      };

  /// If saving fails the choice still applies, and a snack bar says it
  /// wasn't saved.
  Future<void> _choose(
    BuildContext context,
    WidgetRef ref,
    InboxGrouping grouping,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(inboxGroupingControllerProvider.notifier).choose(grouping);
    } on AppError catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(appErrorText(l10n, error))));
    }
  }
}

/// Part of the quilt, from top to bottom.
sealed class _Strip {
  const _Strip();
}

final class _GroupName extends _Strip {
  const _GroupName(this.group);
  final InboxGroup group;
}

final class _Patches extends _Strip {
  const _Patches(this.rows);
  final List<InboxRow> rows;
}

/// Read letters as the patches of a quilt, in [groups]; a capsule is one
/// patch. Tapping a patch tells about its letter below that patch's strip,
/// one at a time, and tapping it again hides that. A sliver that builds only
/// the strips near the screen.
class MemoryQuilt extends StatefulWidget {
  const MemoryQuilt(this.groups, {super.key});

  final List<InboxGroup> groups;

  @override
  State<MemoryQuilt> createState() => _MemoryQuiltState();
}

class _MemoryQuiltState extends State<MemoryQuilt> {
  /// The ID of the chosen letter or capsule.
  String? _chosen;

  /// The details of the chosen patch; a new key for each choice, so one
  /// strip's never move to another.
  GlobalKey _detailsKey = GlobalKey();

  static const _patchSize = 56.0;

  /// From the screen's edge to the patches.
  static const _margin = 12.0;
  static const _padding = 8.0;

  void _toggle(BuildContext strip, String id) {
    final opening = id != _chosen;
    if (opening) _keepInPlace(strip);
    setState(() {
      _chosen = opening ? id : null;
      _detailsKey = GlobalKey();
    });
    if (opening) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  /// Details that close above [strip] would pull it up, away from the
  /// finger; scrolls back by their height.
  void _keepInPlace(BuildContext strip) {
    final closing = _detailsKey.currentContext?.findRenderObject();
    if (closing is! RenderBox) return;
    final tapped = strip.findRenderObject()! as RenderBox;
    final above =
        closing.localToGlobal(Offset.zero).dy <
        tapped.localToGlobal(Offset.zero).dy;
    if (!above) return;
    final position = Scrollable.of(strip).position;
    position.jumpTo(
      max(position.minScrollExtent, position.pixels - closing.size.height),
    );
  }

  /// Scrolls just enough to show the chosen patch's details, and the patch
  /// above them.
  void _reveal() {
    if (!mounted) return;
    final details = _detailsKey.currentContext?.findRenderObject();
    if (details is! RenderBox) return;
    details.showOnScreen(
      rect: Rect.fromLTRB(
        0,
        -2 * _patchSize,
        details.size.width,
        details.size.height + FadeOutBottom.height,
      ),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final knit = Knit.of(context);
    // The builder below runs on every scrolled frame; the same list again
    // leaves the strips as they are.
    double? width;
    late Widget list;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: _margin),
      sliver: DecoratedSliver(
        decoration: BoxDecoration(
          color: knit.fabric,
          border: Border.all(color: knit.outline, width: 2),
          borderRadius: const BorderRadius.all(Radius.circular(20)),
        ),
        sliver: SliverPadding(
          padding: const EdgeInsets.fromLTRB(_padding, 4, _padding, 12),
          sliver: SliverLayoutBuilder(
            builder: (context, constraints) {
              if (width != constraints.crossAxisExtent) {
                width = constraints.crossAxisExtent;
                list = _strips(constraints.crossAxisExtent);
              }
              return list;
            },
          ),
        ),
      ),
    );
  }

  Widget _strips(double width) {
    final columns = max(1, width ~/ _patchSize);
    final strips = <_Strip>[
      for (final group in widget.groups) ...[
        _GroupName(group),
        for (var i = 0; i < group.rows.length; i += columns)
          _Patches(
            group.rows.sublist(i, min(i + columns, group.rows.length)),
          ),
      ],
    ];
    return SliverList.builder(
      itemCount: strips.length,
      itemBuilder: (_, i) => switch (strips[i]) {
        _GroupName(:final group) => _GroupHeader(group),
        _Patches(:final rows) => _strip(rows, width / columns),
      },
    );
  }

  /// A strip of patches. Screen readers go through them in order, and to the
  /// details right after the chosen one.
  Widget _strip(List<InboxRow> rows, double size) {
    final chosen = rows.where((row) => row.id == _chosen).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // The chosen patch lies over its neighbours.
              for (final (i, row) in [
                for (final (i, row) in rows.indexed)
                  if (row != chosen) (i, row),
                if (chosen != null) (rows.indexOf(chosen), chosen),
              ])
                PositionedDirectional(
                  key: ValueKey(row.id),
                  start: i * size,
                  width: size,
                  height: size,
                  child: Builder(
                    builder: (context) => _Patch(
                      row,
                      order: i.toDouble(),
                      chosen: row == chosen,
                      onTap: () => _toggle(context, row.id),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (chosen != null)
          Semantics(
            key: _detailsKey,
            container: true,
            explicitChildNodes: true,
            sortKey: OrdinalSortKey(rows.indexOf(chosen) + 0.5),
            child: _Details(chosen),
          ),
      ],
    );
  }
}

/// A group's name and how many letters it has.
class _GroupHeader extends StatelessWidget {
  const _GroupHeader(this.group);

  final InboxGroup group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Semantics(
        header: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 14, 6, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  switch (group.label) {
                    YearGroupLabel(:final year) => MaterialLocalizations.of(
                      context,
                    ).formatYear(DateTime(year)),
                    PlaceGroupLabel(:final place) => place,
                    NoPlaceGroupLabel() => l10n.inboxNoPlace,
                  },
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.inboxGroupCount(group.letterCount),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the marks on a letter's patch stand for.
List<String> _attachments(AppLocalizations l10n, InboxRow row) => [
  if (row case LetterEntry(:final letter)) ...[
    if (letter.hasImage) l10n.inboxWithPhoto,
    if (letter.hasAudio) l10n.inboxWithVoice,
  ],
];

void _readAgain(BuildContext context, InboxRow row) => context.go(switch (row) {
  LetterEntry(:final letter) => Routes.message(letter.id),
  CapsuleEntry(:final capsule) => Routes.openedCapsule(capsule.id),
});

/// One letter or capsule. Screen readers hear its date and marks, and can
/// read it again without going through the details.
class _Patch extends StatelessWidget {
  const _Patch(
    this.row, {
    required this.order,
    required this.chosen,
    required this.onTap,
  });

  final InboxRow row;

  /// Its place in the strip, to screen readers.
  final double order;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      sortKey: OrdinalSortKey(order),
      button: true,
      expanded: chosen,
      label: switch (row) {
        LetterEntry(:final letter) => [
          inboxWrittenText(context, letter),
          ..._attachments(l10n, row),
        ],
        CapsuleEntry(:final capsule, :final letters) => [
          l10n.inboxCapsule,
          capsule.name,
          inboxArrivalText(context, letters.first),
        ],
      }.join(', '),
      customSemanticsActions: {
        CustomSemanticsAction(label: l10n.inboxReadAgain): () =>
            _readAgain(context, row),
      },
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          QuiltPatch(
            fabric: QuiltFabric.of(row.id),
            marks: switch (row) {
              LetterEntry(:final letter) => [
                if (letter.hasImage) Icons.image_outlined,
                if (letter.hasAudio) Icons.graphic_eq,
              ],
              CapsuleEntry() => const [Icons.favorite_border],
            },
            lifted: chosen,
          ),
          // Above the fabric, so its ink shows.
          Material(
            type: MaterialType.transparency,
            child: InkWell(onTap: onTap),
          ),
        ],
      ),
    );
  }
}

/// About the chosen patch, on a card. A capsule tells only how many letters
/// it holds: what they say, and where, is each guest's own.
class _Details extends StatelessWidget {
  const _Details(this.row);

  final InboxRow row;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final knit = Knit.of(context);
    final small = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final marks = _attachments(l10n, row);
    return Card(
      margin: const EdgeInsets.fromLTRB(0, 12, 0, 8),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...switch (row) {
              LetterEntry(:final letter) => [
                Text(
                  inboxWrittenText(context, letter),
                  style: theme.textTheme.titleMedium,
                ),
                Text(inboxArrivalText(context, letter), style: small),
                if (letter.place case final place?) Text(place, style: small),
                if (letter.firstLine case final line?)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      line,
                      style: knit.letter,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              CapsuleEntry(:final capsule, :final letters) => [
                Text(capsule.name, style: theme.textTheme.titleMedium),
                Text(inboxArrivalText(context, letters.first), style: small),
                Text(l10n.inboxGroupCount(letters.length), style: small),
              ],
            },
            const SizedBox(height: 12),
            Wrap(
              alignment: marks.isEmpty
                  ? WrapAlignment.end
                  : WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                if (marks.isNotEmpty)
                  Text(
                    marks.join('\n'),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                FilledButton(
                  onPressed: () => _readAgain(context, row),
                  child: Text(l10n.inboxReadAgain),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
